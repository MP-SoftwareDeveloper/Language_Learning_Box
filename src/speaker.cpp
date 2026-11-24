#include "speaker.h"
#include "cardstore.h"

#include <QSettings>
#include <QAudioOutput>
#include <QCryptographicHash>
#include <QDateTime>
#include <QFileInfo>
#include "appmode.h"
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QMediaPlayer>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QUrlQuery>

#include <QCoreApplication>
#include <QJSEngine>
#include <QQmlEngine>
#include <QDebug>

Speaker *Speaker::create(QQmlEngine *, QJSEngine *engine)
{
    static Speaker *s = new Speaker(QCoreApplication::instance());
    engine->setObjectOwnership(s, QJSEngine::CppOwnership);
    return s;
}

Speaker::Speaker(QObject *parent)
    : QObject(parent)
    , m_tts(new QTextToSpeech(this))
{
    // Android initialises its engine asynchronously: locale lists are only
    // meaningful once the first Ready arrives.
    connect(m_tts, &QTextToSpeech::stateChanged, this, &Speaker::onEngineState);
    connect(m_tts, &QTextToSpeech::errorOccurred, this, [this](auto, const QString &msg) {
        qWarning() << "TTS error:" << msg;
        emit stateChanged();
    });
    if (m_tts->state() == QTextToSpeech::Ready)
        onEngineState(QTextToSpeech::Ready);
    QSettings settings;
    m_cloudKey = settings.value(QStringLiteral("speech/azureKey")).toString().trimmed();
    m_cloudRegion = settings.value(QStringLiteral("speech/azureRegion")).toString().trimmed().toLower();
    // Another learning box may learn another language: voiceAvailable / voiceName change.
    connect(CardStore::instance(), &CardStore::changed, this, &Speaker::stateChanged);
}

QString Speaker::learningTag()
{
    const QString lang = CardStore::instance()->learningLanguage();
    if (lang == QLatin1String("en"))
        return QStringLiteral("en-US");
    if (lang == QLatin1String("sv"))
        return QStringLiteral("sv-SE");
    return QStringLiteral("de-DE");
}

bool Speaker::hasLocale(const QLocale &wanted, bool anyVariant) const
{
    const auto locales = m_tts->availableLocales();
    for (const QLocale &l : locales)
        if (l == wanted || (anyVariant && l.language() == wanted.language()))
            return true;
    return false;
}

bool Speaker::voiceAvailable() const
{
    return hasVoice(learningTag());
}

bool Speaker::hasVoice(const QString &languageTag) const
{
    if (!m_initialised)
        return false;
    return hasLocale(QLocale(languageTag), !languageTag.startsWith(QLatin1String("en")));
}

QString Speaker::voiceName() const
{
    const QString tag = learningTag();
    if (tag == QLatin1String("en-US"))
        return tr("American English");
    if (tag == QLatin1String("sv-SE"))
        return tr("Swedish");
    return tr("German");
}

void Speaker::onEngineState(QTextToSpeech::State s)
{
    if (s == QTextToSpeech::Ready && !m_initialised) {
        m_initialised = true;
        m_germanAvailable = selectLocale(QLocale(QLocale::German, QLocale::Germany));
        if (!m_germanAvailable)
            qWarning() << "TTS: no German voice installed. Available:" << m_tts->availableLocales();
        if (!m_pendingText.isEmpty()) {
            const QString text = std::exchange(m_pendingText, {});
            const QString tag = std::exchange(m_pendingTag, {});
            sayNow(text, tag); // same utterance id as the original request
        }
    }
    emit stateChanged();
}

bool Speaker::selectLocale(const QLocale &wanted, bool anyVariant)
{
    if (m_tts->locale() == wanted)
        return true;
    const auto locales = m_tts->availableLocales();
    // Exact match first, then any locale of the same language (e.g. de_AT).
    for (const QLocale &l : locales) {
        if (l == wanted) {
            m_tts->setLocale(l);
            return true;
        }
    }
    for (const QLocale &l : locales) {
        if (anyVariant && l.language() == wanted.language()) {
            m_tts->setLocale(l);
            return true;
        }
    }
    return false;
}

bool Speaker::ready() const
{
    return m_tts->state() == QTextToSpeech::Ready || m_tts->state() == QTextToSpeech::Speaking;
}

bool Speaker::speaking() const
{
    return m_tts->state() == QTextToSpeech::Speaking || m_lookupId != 0
        || (m_player && m_player->playbackState() == QMediaPlayer::PlayingState);
}
QString Speaker::errorString() const { return m_tts->errorString(); }

int Speaker::speak(const QString &text, const QString &languageTag)
{
    const QString t = text.trimmed();
    if (t.isEmpty())
        return 0;
    const int id = ++m_utterance;
    const QString word = recordingWord(t, languageTag);
    if (!word.isEmpty()) {
        speakRecording(id, word, t, languageTag);
        emit stateChanged();
        return id;
    }
    const QString effective = languageTag.isEmpty() ? learningTag() : languageTag;
    if (cloudUsable(effective)) {
        speakCloud(id, t, effective);
        emit stateChanged();
        return id;
    }
    if (m_player)
        m_player->stop();
    if (m_audioReply)
        m_audioReply->abort();
    m_lookupId = 0;
    if (!m_initialised) {
        m_pendingText = t;
        m_pendingTag = languageTag;
    } else if (!sayNow(t, languageTag)) {
        emit stateChanged();
        return 0;
    }
    emit stateChanged();
    return id;
}

bool Speaker::sayNow(const QString &text, const QString &languageTag)
{
    const QString tag = languageTag.isEmpty() ? learningTag() : languageTag;
    // American English only: no British / Australian voice instead.
    if (!selectLocale(QLocale(tag), !tag.startsWith(QLatin1String("en"))))
        return false;
    m_tts->stop();
    m_tts->say(text);
    return true;
}

void Speaker::stop()
{
    m_lookupId = 0;
    if (m_audioReply)
        m_audioReply->abort();
    if (m_player)
        m_player->stop();
    m_tts->stop();
    emit stateChanged();
}

// ---- human recordings for single German words ------------------------------------------------------

QString Speaker::recordingWord(const QString &text, const QString &languageTag)
{
    const QString tag = languageTag.isEmpty() ? learningTag() : languageTag;
    if (!tag.startsWith(QLatin1String("de")))
        return {};
    QString w = text.trimmed();
    static const QRegularExpression edges(QStringLiteral("^[^\\p{L}]+|[^\\p{L}]+$"));
    w.remove(edges);
    static const QRegularExpression oneWord(QStringLiteral("^[\\p{L}]+(-[\\p{L}]+)*$"));
    if (w.size() < 2 || w.size() > 40 || !oneWord.match(w).hasMatch())
        return {};
    return w;
}

QString Speaker::audioDir() const
{
    const QString d = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + QStringLiteral("/audio");
    QDir().mkpath(d);
    return d;
}

void Speaker::fallbackToVoice(int id, const QString &text, const QString &tag)
{
    if (id != m_utterance || m_lookupId != id)
        return;
    if (cloudUsable(tag.isEmpty() ? learningTag() : tag))
        speakCloud(id, text, tag.isEmpty() ? learningTag() : tag);
    else
        systemVoice(id, text, tag);
}

void Speaker::systemVoice(int id, const QString &text, const QString &tag)
{
    if (id != m_utterance || m_lookupId != id)
        return; // something newer started, or the user pressed stop
    m_lookupId = 0;
    if (!m_initialised) {
        m_pendingText = text;
        m_pendingTag = tag;
    } else if (!sayNow(text, tag)) {
        qWarning() << "TTS: no voice for" << tag;
    }
    emit stateChanged();
}

void Speaker::speakRecording(int id, const QString &word, const QString &text, const QString &tag)
{
    m_tts->stop();
    if (m_player)
        m_player->stop();
    if (m_audioReply)
        m_audioReply->abort();
    m_lookupId = id;

    // File names are "De-" + the word as Wiktionary writes it: nouns capitalised, the rest lower case.
    QStringList names;
    for (const QString &v : {word, QString(word.at(0).toUpper()) + word.mid(1), QString(word.at(0).toLower()) + word.mid(1)}) {
        const QString n = QStringLiteral("De-") + v + QStringLiteral(".ogg");
        if (!names.contains(n))
            names.append(n);
    }
    const QString dir = audioDir();
    for (const QString &n : std::as_const(names)) {
        if (QFile::exists(dir + QLatin1Char('/') + n)) {
            playRecordingFile(id, dir + QLatin1Char('/') + n, text, tag);
            return;
        }
    }
    QSettings settings;
    QStringList missing = settings.value(QStringLiteral("audio/missing")).toStringList();
    const QString key = word.toLower();
    if (missing.contains(key)) { // asked before: Commons has no recording
        fallbackToVoice(id, text, tag);
        return;
    }

    if (!m_nam) {
        m_nam = new QNetworkAccessManager(this);
        m_nam->setTransferTimeout(6000);
    }
    QStringList titles;
    for (const QString &n : std::as_const(names))
        titles << QStringLiteral("File:") + n;
    QUrl api(QStringLiteral("https://commons.wikimedia.org/w/api.php"));
    QUrlQuery q;
    q.addQueryItem(QStringLiteral("action"), QStringLiteral("query"));
    q.addQueryItem(QStringLiteral("titles"), titles.join(QLatin1Char('|')));
    q.addQueryItem(QStringLiteral("prop"), QStringLiteral("imageinfo"));
    q.addQueryItem(QStringLiteral("iiprop"), QStringLiteral("url"));
    q.addQueryItem(QStringLiteral("format"), QStringLiteral("json"));
    q.addQueryItem(QStringLiteral("formatversion"), QStringLiteral("2"));
    api.setQuery(q);
    QNetworkRequest req(api);
    req.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("LearningBox (Qt)"));
    QNetworkReply *reply = m_nam->get(req);
    m_audioReply = reply;
    connect(reply, &QNetworkReply::finished, this, [=, this] {
        reply->deleteLater();
        if (id != m_lookupId)
            return; // stopped or replaced
        if (reply->error() != QNetworkReply::NoError) {
            qInfo().noquote() << "LB-audio lookup failed:" << word << reply->errorString();
            fallbackToVoice(id, text, tag); // offline: not remembered as "no recording"
            return;
        }
        // The first existing file in our order of preference.
        QHash<QString, QString> urls;
        for (const QJsonValue &p : QJsonDocument::fromJson(reply->readAll()).object()
                                       .value(QStringLiteral("query")).toObject().value(QStringLiteral("pages")).toArray()) {
            const QJsonObject o = p.toObject();
            const QJsonArray info = o.value(QStringLiteral("imageinfo")).toArray();
            if (!o.value(QStringLiteral("missing")).toBool() && !info.isEmpty())
                urls.insert(o.value(QStringLiteral("title")).toString().mid(5), // without "File:"
                            info.at(0).toObject().value(QStringLiteral("url")).toString());
        }
        QString name, url;
        for (const QString &n : names) {
            // Commons writes spaces as underscores in some answers
            const QString t = urls.contains(n) ? n : QString(n).replace(u'_', u' ');
            if (urls.contains(t)) { name = n; url = urls.value(t); break; }
        }
        if (url.isEmpty()) {
            qInfo().noquote() << "LB-audio no recording for" << word;
            QStringList m = QSettings().value(QStringLiteral("audio/missing")).toStringList();
            if (!m.contains(key)) {
                m.append(key);
                QSettings().setValue(QStringLiteral("audio/missing"), m);
            }
            fallbackToVoice(id, text, tag);
            return;
        }
        QUrl fileUrl(url);
        fileUrl.setQuery(QString()); // drop the utm_ tracking parameters
        QNetworkRequest dl(fileUrl);
        dl.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("LearningBox (Qt)"));
        QNetworkReply *file = m_nam->get(dl);
        m_audioReply = file;
        connect(file, &QNetworkReply::finished, this, [=, this] {
            file->deleteLater();
            if (id != m_lookupId)
                return;
            const QByteArray data = file->readAll();
            if (file->error() != QNetworkReply::NoError || data.size() < 200) {
                qInfo().noquote() << "LB-audio download failed:" << word << file->errorString();
                fallbackToVoice(id, text, tag);
                return;
            }
            const QString path = audioDir() + QLatin1Char('/') + name;
            QFile f(path);
            if (!f.open(QIODevice::WriteOnly) || f.write(data) != data.size()) {
                fallbackToVoice(id, text, tag);
                return;
            }
            f.close();
            qInfo().noquote() << "LB-audio saved" << name << data.size() << "bytes";
            playRecordingFile(id, path, text, tag);
        });
    });
}

void Speaker::playRecordingFile(int id, const QString &path, const QString &text, const QString &tag)
{
    if (!m_player) {
        m_player = new QMediaPlayer(this);
        m_audioOut = new QAudioOutput(this);
        m_player->setAudioOutput(m_audioOut);
        connect(m_player, &QMediaPlayer::playbackStateChanged, this, [this] { emit stateChanged(); });
        connect(m_player, &QMediaPlayer::errorOccurred, this, [this](QMediaPlayer::Error, const QString &msg) {
            qWarning() << "LB-audio playback error:" << msg;
            const int id = m_playingId;
            m_playingId = 0;
            if (id != 0 && id == m_utterance) {
                m_lookupId = id; // let systemVoice() accept it
                systemVoice(id, m_playText, m_playTag);
            }
        });
    }
    m_playText = text; // for the fallback if the file cannot be played
    m_playTag = tag;
    m_playingId = id;
    qInfo().noquote() << "LB-audio play" << path;
    m_lookupId = 0;
    m_player->setSource(QUrl::fromLocalFile(path));
    m_player->play();
    emit stateChanged();
}

// ---- Azure neural voice (optional, own key) -----------------------------------------------------------

static QString cloudVoiceName(const QString &tag)
{
    if (tag.startsWith(QLatin1String("de")))
        return QStringLiteral("de-DE-KatjaNeural");
    if (tag.startsWith(QLatin1String("en")))
        return QStringLiteral("en-US-JennyNeural");
    if (tag.startsWith(QLatin1String("sv")))
        return QStringLiteral("sv-SE-SofieNeural");
    return {}; // e.g. Persian: the phone's voice
}

void Speaker::setCloudKey(const QString &key)
{
    const QString k = key.trimmed();
    if (k == m_cloudKey)
        return;
    m_cloudKey = k;
    m_cloudBlockedUntil = 0;
    QSettings().setValue(QStringLiteral("speech/azureKey"), k);
    emit cloudChanged();
}

void Speaker::setCloudRegion(const QString &region)
{
    const QString r = region.trimmed().toLower();
    if (r == m_cloudRegion)
        return;
    m_cloudRegion = r;
    m_cloudBlockedUntil = 0;
    QSettings().setValue(QStringLiteral("speech/azureRegion"), r);
    emit cloudChanged();
}

bool Speaker::cloudUsable(const QString &tag) const
{
    return cloudConfigured() && AppMode::instance()->full() && !cloudVoiceName(tag).isEmpty()
        && QDateTime::currentSecsSinceEpoch() >= m_cloudBlockedUntil;
}

void Speaker::synthesize(const QString &text, const QString &tag, std::function<void(const QString &, const QString &)> done)
{
    const QString voice = cloudVoiceName(tag);
    const QString dir = audioDir() + QStringLiteral("/tts");
    QDir().mkpath(dir);
    const QString path = dir + QLatin1Char('/')
        + QString::fromLatin1(QCryptographicHash::hash((voice + QLatin1Char('|') + text).toUtf8(), QCryptographicHash::Sha1).toHex())
        + QStringLiteral(".mp3");
    if (QFileInfo(path).size() > 200) { // said before: no network needed
        done(path, QString());
        return;
    }
    if (!m_nam) {
        m_nam = new QNetworkAccessManager(this);
        m_nam->setTransferTimeout(6000);
    }
    const QString lang = voice.left(5);
    const QByteArray ssml = "<speak version='1.0' xml:lang='" + lang.toUtf8() + "'><voice xml:lang='" + lang.toUtf8()
        + "' name='" + voice.toUtf8() + "'>" + text.toHtmlEscaped().toUtf8() + "</voice></speak>";
    QNetworkRequest req(QUrl(QStringLiteral("https://%1.tts.speech.microsoft.com/cognitiveservices/v1").arg(m_cloudRegion)));
    req.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/ssml+xml"));
    req.setRawHeader("Ocp-Apim-Subscription-Key", m_cloudKey.toUtf8());
    req.setRawHeader("X-Microsoft-OutputFormat", "audio-24khz-48kbitrate-mono-mp3");
    req.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("LearningBox (Qt)"));
    QNetworkReply *reply = m_nam->post(req, ssml);
    m_audioReply = reply;
    connect(reply, &QNetworkReply::finished, this, [=, this] {
        reply->deleteLater();
        const QByteArray data = reply->readAll();
        const int http = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        if (reply->error() != QNetworkReply::NoError || data.size() < 200) {
            QString message = reply->errorString();
            if (http == 401 || http == 403)
                message = tr("The key or the region is wrong (HTTP %1).").arg(http);
            else if (http == 429)
                message = tr("The free quota is used up or too many requests (HTTP 429).");
            if (http == 401 || http == 403 || http == 429)
                m_cloudBlockedUntil = QDateTime::currentSecsSinceEpoch() + 600; // the phone's voice for 10 minutes
            qInfo().noquote() << "LB-voice failed:" << message;
            done(QString(), message);
            return;
        }
        QFile f(path);
        if (!f.open(QIODevice::WriteOnly) || f.write(data) != data.size()) {
            done(QString(), tr("Cannot save the audio file."));
            return;
        }
        f.close();
        qInfo().noquote() << "LB-voice saved" << data.size() << "bytes for" << text.left(40);
        const auto files = QDir(dir).entryInfoList(QDir::Files, QDir::Time); // newest first: keep 300
        for (qsizetype i = 300; i < files.size(); ++i)
            QFile::remove(files.at(i).absoluteFilePath());
        done(path, QString());
    });
}

void Speaker::speakCloud(int id, const QString &text, const QString &tag)
{
    m_tts->stop();
    if (m_player)
        m_player->stop();
    if (m_audioReply)
        m_audioReply->abort();
    m_lookupId = id;
    synthesize(text, tag, [this, id, text, tag](const QString &path, const QString &) {
        if (id != m_lookupId)
            return; // stopped or replaced
        if (path.isEmpty())
            systemVoice(id, text, tag);
        else
            playRecordingFile(id, path, text, tag);
    });
}

void Speaker::testCloud()
{
    if (m_cloudTesting)
        return;
    if (!cloudConfigured()) {
        emit cloudTested(false, tr("Enter the key and the region first (Azure portal \u2192 your Speech resource \u2192 Keys and Endpoint)."));
        return;
    }
    m_cloudTesting = true;
    emit cloudChanged();
    m_cloudBlockedUntil = 0;
    const int id = ++m_utterance;
    m_lookupId = id;
    synthesize(QStringLiteral("Hallo, das ist ein Test."), QStringLiteral("de-DE"), [this, id](const QString &path, const QString &error) {
        m_cloudTesting = false;
        emit cloudChanged();
        if (path.isEmpty()) {
            m_lookupId = 0;
            emit cloudTested(false, error);
            return;
        }
        emit cloudTested(true, tr("The key works. You should hear a German sentence."));
        playRecordingFile(id, path, QString(), QString());
    });
}
