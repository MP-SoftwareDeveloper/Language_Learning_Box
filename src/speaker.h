#pragma once

#include <QObject>
#include <QPointer>
#include <QTextToSpeech>
#include <QtQml/qqmlregistration.h>

class QQmlEngine;
class QJSEngine;
class QMediaPlayer;
class QAudioOutput;
class QNetworkAccessManager;
class QNetworkReply;

// Thin wrapper over QTextToSpeech. On Android this drives the system TTS engine
// (Google TTS etc.) through Qt's own plugin, so no project Java is required.
class Speaker : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(bool ready READ ready NOTIFY stateChanged)
    Q_PROPERTY(bool speaking READ speaking NOTIFY stateChanged)
    // Id of the latest speak() request, so each 🔊 button can tell whether the current
    // speech is its own (only that one shows ⏹).
    Q_PROPERTY(int utterance READ utterance NOTIFY stateChanged)
    Q_PROPERTY(bool germanAvailable READ germanAvailable NOTIFY stateChanged)
    // Voice for the language of the selected learning box (German, or American English only).
    Q_PROPERTY(bool voiceAvailable READ voiceAvailable NOTIFY stateChanged)
    Q_PROPERTY(QString voiceName READ voiceName NOTIFY stateChanged) // "German" / "American English"
    Q_PROPERTY(QString errorString READ errorString NOTIFY stateChanged)
    // The German voice chosen in Settings ("" = the phone's default).
    Q_PROPERTY(QString germanVoice READ germanVoice WRITE setGermanVoice NOTIFY voicesChanged)

public:
    static Speaker *create(QQmlEngine *, QJSEngine *);

    bool ready() const;
    bool speaking() const;
    int utterance() const { return m_utterance; }
    bool germanAvailable() const { return m_germanAvailable; }
    bool voiceAvailable() const;
    QString voiceName() const;
    // BCP-47 tag of the learning language: "de-DE", "en-US" or "sv-SE".
    static QString learningTag();
    QString errorString() const;
    QString germanVoice() const { return m_germanVoice; }
    void setGermanVoice(const QString &name);
    // The voices the phone offers for German: [{name, label}], for the Settings list.
    Q_INVOKABLE QVariantList germanVoices();

    // languageTag: BCP-47 such as "de-DE", "en-US" or "fa-IR"; empty = the language of the
    // selected learning box. Returns the utterance id, 0 if nothing is spoken (empty text or
    // no such voice).
    Q_INVOKABLE int speak(const QString &text, const QString &languageTag = QString());
    Q_INVOKABLE void stop();
    // Is there a voice for "de-DE" / "en-US" / "sv-SE" (English: American only)?
    Q_INVOKABLE bool hasVoice(const QString &languageTag) const;

signals:
    void stateChanged();
    void voicesChanged();

private:
    explicit Speaker(QObject *parent = nullptr);
    void onEngineState(QTextToSpeech::State s);
    // `anyVariant`: accept another country of the same language (de_AT for de_DE); off for
    // English, which must be American.
    bool selectLocale(const QLocale &wanted, bool anyVariant = true);
    bool hasLocale(const QLocale &wanted, bool anyVariant) const;

    QTextToSpeech *m_tts = nullptr;
    bool m_germanAvailable = false;
    bool m_initialised = false;
    bool sayNow(const QString &text, const QString &languageTag);

    int m_utterance = 0;
    QString m_pendingText;
    QString m_pendingTag;

    // Single German words are played from a human recording (Wikimedia Commons "De-<word>.ogg", CC BY-SA),
    // because the phone's computer voice mispronounces short words such as "wir". No recording (or no
    // connection) = the computer voice speaks as before. Recordings are cached; words without one are remembered.
    static QString recordingWord(const QString &text, const QString &languageTag);
    void speakRecording(int id, const QString &word, const QString &text, const QString &tag);
    void playRecordingFile(int id, const QString &path, const QString &text, const QString &tag);
    void fallbackToVoice(int id, const QString &text, const QString &tag); // the phone's own voice
    void applyVoice(const QString &tag);
    QString m_germanVoice;
    QString audioDir() const;
    QNetworkAccessManager *m_nam = nullptr;
    QPointer<QNetworkReply> m_audioReply;
    QMediaPlayer *m_player = nullptr;
    QAudioOutput *m_audioOut = nullptr;
    int m_lookupId = 0; // the utterance whose recording is being fetched (0 = none)
    int m_playingId = 0; // the utterance the player plays
    QString m_playText, m_playTag;
};
