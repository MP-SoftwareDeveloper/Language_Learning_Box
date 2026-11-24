#include "speaker.h"
#include "cardstore.h"

#include <QSettings>
#include <QAudioOutput>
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
    m_germanVoice = QSettings().value(QStringLiteral("speech/germanVoice")).toString();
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
    applyVoice(tag);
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
                m_lookupId = id; // let fallbackToVoice() accept it
                fallbackToVoice(id, m_playText, m_playTag);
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

// ---- the German voice chosen in Settings --------------------------------------------------------------

void Speaker::setGermanVoice(const QString &name)
{
    if (name == m_germanVoice)
        return;
    m_germanVoice = name;
    QSettings().setValue(QStringLiteral("speech/germanVoice"), name);
    emit voicesChanged();
}

QVariantList Speaker::germanVoices()
{
    QVariantList out;
    if (!m_initialised || !selectLocale(QLocale(QLocale::German, QLocale::Germany)))
        return out;
    for (const QVoice &v : m_tts->availableVoices()) {
        QString label = v.name();
        if (v.gender() == QVoice::Female)
            label += tr(" (female)");
        else if (v.gender() == QVoice::Male)
            label += tr(" (male)");
        out.append(QVariantMap{{QStringLiteral("name"), v.name()}, {QStringLiteral("label"), label}});
    }
    return out;
}

void Speaker::applyVoice(const QString &tag)
{
    if (m_germanVoice.isEmpty() || !tag.startsWith(QLatin1String("de")))
        return; // the phone's default voice
    for (const QVoice &v : m_tts->availableVoices()) {
        if (v.name() == m_germanVoice) {
            m_tts->setVoice(v);
            return;
        }
    }
}
