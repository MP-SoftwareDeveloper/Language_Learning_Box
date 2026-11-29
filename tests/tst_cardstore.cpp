#include <QtTest>
#include <QSignalSpy>
#include <QDir>
#include <QImage>
#include <QSet>
#include <QSettings>
#include <QStandardPaths>

#include "cardstore.h"
#include "reviewsession.h"

// Runs against a throw-away database: QStandardPaths test mode redirects AppDataLocation.
class TstCardStore : public QObject
{
    Q_OBJECT

    QString imageDir() const
    {
        return QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + QStringLiteral("/images");
    }
    int imageFiles() const { return int(QDir(imageDir()).entryList(QDir::Files).size()); }
    QString makePhoto(const QString &name)
    {
        const QString path = QDir::temp().filePath(name);
        QImage img(1600, 1200, QImage::Format_RGB32);
        img.fill(Qt::darkGreen);
        img.save(path);
        return path;
    }

private slots:
    void initTestCase()
    {
        QStandardPaths::setTestModeEnabled(true);
        QDir(QStandardPaths::writableLocation(QStandardPaths::AppDataLocation)).removeRecursively();
        QSettings().remove(QStringLiteral("learningbox/hiddenCollections")); // ids are reused by a fresh database
        QSettings().remove(QStringLiteral("review")); // settings outlive the throw-away database
        QSettings().remove(QStringLiteral("translation"));
        QVERIFY2(CardStore::instance()->ready(), qPrintable(CardStore::instance()->lastError()));
    }

    // Regression: a null deck/image QString was bound as SQL NULL -> NOT NULL constraint failure.
    void addCardWithoutDeckOrImage()
    {
        auto *s = CardStore::instance();
        const int id = s->addCard(QStringLiteral("der Hund"), QStringLiteral("سگ"), QString());
        QVERIFY2(id > 0, qPrintable(s->lastError()));
        const auto c = s->cardById(id);
        QVERIFY(c);
        QCOMPARE(c->deck, QString());
        QCOMPARE(c->image, QString());
        QCOMPARE(c->box, 1);
    }

    void bulkAddSkipsDuplicates()
    {
        auto *s = CardStore::instance();
        QList<Card> cards(2);
        cards[0].front = QStringLiteral("DER HUND"); // already there, case-insensitive
        cards[1].front = QStringLiteral("die Katze");
        QCOMPARE(s->addCards(cards, QStringLiteral("Test · K1")), 1);
        QCOMPARE(s->addCards(cards, QStringLiteral("Test · K1")), 0);
    }

    void manualMoveBetweenBoxes()
    {
        auto *s = CardStore::instance();
        const int id = s->addCard(QStringLiteral("das Fenster"), QStringLiteral("پنجره"), QString());
        QVERIFY(id > 0);
        s->recordAnswer(id, false);                     // some history that a move must keep
        QVERIFY(s->moveCard(id, 3));
        auto c = s->cardById(id);
        QCOMPARE(c->box, 3);
        QCOMPARE(c->reviews, 1);
        QCOMPARE(c->dueAt.date(), QDate::currentDate().addDays(4)); // box 3 interval
        bool listed = false;
        for (const QVariant &v : s->cardsInBox(3))
            listed = listed || v.toMap().value(QStringLiteral("id")).toInt() == id;
        QVERIFY(listed);
        for (const QVariant &v : s->cardsInBox(2))
            QVERIFY(v.toMap().value(QStringLiteral("id")).toInt() != id);

        QVERIFY(s->moveCard(id, 6));                    // Learned: not scheduled
        c = s->cardById(id);
        QCOMPARE(c->box, 6);
        QVERIFY(!c->dueAt.isValid());
        QVERIFY(s->moveCard(id, 5));                    // back from Learned
        QCOMPARE(s->cardById(id)->box, 5);
        QVERIFY(!s->moveCard(99999, 2));                // unknown card
    }

    void learningBoxesAreSeparate()
    {
        auto *s = CardStore::instance();
        const int first = s->currentCollection();
        QVERIFY(first > 0);
        QVERIFY(!s->currentCollectionName().isEmpty());
        const int total1 = s->totalCount();

        const int a2 = s->createCollection(QStringLiteral("Netzwerk neu A2"));
        QVERIFY(a2 > 0);
        QCOMPARE(s->currentCollection(), first);            // created, not selected
        s->selectCollection(a2);
        QCOMPARE(s->currentCollection(), a2);
        QCOMPARE(s->currentCollectionName(), QStringLiteral("Netzwerk neu A2"));
        QCOMPARE(s->totalCount(), 0);                        // a new box is empty
        QVERIFY(s->addCard(QStringLiteral("der Hund"), QStringLiteral("dog"), QString()) > 0); // same word as box 1: allowed
        QCOMPARE(s->totalCount(), 1);
        QCOMPARE(s->dueCount(), 1);

        // Selected one is first in the list, remembered in the settings
        QVariantList list = s->collections();
        QCOMPARE(list.first().toMap().value(QStringLiteral("id")).toInt(), a2);
        QVERIFY(list.first().toMap().value(QStringLiteral("current")).toBool());
        QCOMPARE(list.first().toMap().value(QStringLiteral("total")).toInt(), 1);
        QCOMPARE(QSettings().value(QStringLiteral("learningbox/current")).toInt(), a2);

        s->selectCollection(first);
        QCOMPARE(s->totalCount(), total1);                   // back to the first one's cards
        list = s->collections();
        QCOMPARE(list.first().toMap().value(QStringLiteral("id")).toInt(), first);
        QCOMPARE(list.at(1).toMap().value(QStringLiteral("boxCounts")).toList().at(0).toInt(), 1);

        QVERIFY(s->renameCollection(a2, QStringLiteral("A2")));
        QVERIFY(s->deleteCollection(a2));                    // with its card
        QCOMPARE(s->collections().size(), 1);
        QVERIFY(!s->deleteCollection(first));                // never the last one
        QCOMPARE(s->currentCollection(), first);
    }

    // Start over: all cards of the selected learning box back to Box 1, other learning boxes
    // untouched, optional spread and statistics, exact undo.
    void startOverAndUndo()
    {
        auto *s = CardStore::instance();
        const int other = s->currentCollection();
        const int otherCard = s->addCard(QStringLiteral("das Nachbarwort"), QString(), QString());
        QVERIFY(s->moveCard(otherCard, 4));

        const int lb = s->createCollection(QStringLiteral("Reset test"));
        s->selectCollection(lb);
        QList<int> ids;
        for (int i = 0; i < 10; ++i)
            ids << s->addCard(QStringLiteral("Wort %1").arg(i), QString(), QString());
        QVERIFY(s->moveCard(ids[0], 3));
        QVERIFY(s->moveCard(ids[1], 5));
        QVERIFY(s->moveCard(ids[2], 6)); // learned
        QVERIFY(s->recordAnswer(ids[3], false));
        const auto before1 = *s->cardById(ids[1]);
        const auto before3 = *s->cardById(ids[3]);

        // Learned cards excluded
        QCOMPARE(s->resetCount(false), 9);
        QCOMPARE(s->resetCollection(false, 1, false), 9);
        QVERIFY(s->canUndoReset());
        QCOMPARE(s->cardById(ids[2])->box, 6);
        QCOMPARE(s->cardById(ids[1])->box, 1);
        QCOMPARE(s->cardById(ids[3])->lapses, before3.lapses); // statistics kept
        QCOMPARE(s->dueCount(), 9);

        // Undo restores box, due date and statistics
        QVERIFY(s->undoReset());
        QVERIFY(!s->canUndoReset());
        QCOMPARE(s->cardById(ids[1])->box, before1.box);
        QCOMPARE(s->cardById(ids[1])->dueAt, before1.dueAt);
        QCOMPARE(s->cardById(ids[0])->box, 3);

        // Everything, spread over 5 days, statistics cleared
        QCOMPARE(s->resetCollection(true, 5, true), 10);
        QCOMPARE(s->cardById(ids[2])->box, 1);
        QCOMPARE(s->cardById(ids[3])->lapses, 0);
        QCOMPARE(s->dueCount(), 2); // 10 cards over 5 days: 2 today
        QSet<QDate> days;
        for (int id : std::as_const(ids))
            days.insert(s->cardById(id)->dueAt.date());
        QCOMPARE(days.size(), 5);

        // One box only
        QVERIFY(s->moveCard(ids[4], 2));
        QVERIFY(s->moveCard(ids[5], 2));
        QCOMPARE(s->resetCount(true, 2), 2);
        QCOMPARE(s->resetBox(2), 2);
        QCOMPARE(s->cardById(ids[4])->box, 1);
        QCOMPARE(s->resetBox(1), 0); // Box 1 itself: nothing to do

        // The other learning box was not touched
        s->selectCollection(other);
        QCOMPARE(s->cardById(otherCard)->box, 4);
        s->deleteCollection(lb);
    }

    // Each learning box has its language; German by default.
    void learningLanguagePerBox()
    {
        auto *s = CardStore::instance();
        const int first = s->currentCollection();
        QCOMPARE(s->learningLanguage(), QStringLiteral("de"));
        const int en = s->createCollection(QStringLiteral("English A2"), QStringLiteral("en"));
        const int de = s->createCollection(QStringLiteral("Deutsch B1"));
        s->selectCollection(en);
        QCOMPARE(s->learningLanguage(), QStringLiteral("en"));
        bool found = false;
        for (const QVariant &v : s->collections())
            if (v.toMap().value(QStringLiteral("id")).toInt() == en) {
                QCOMPARE(v.toMap().value(QStringLiteral("language")).toString(), QStringLiteral("en"));
                found = true;
            }
        QVERIFY(found);
        s->selectCollection(de);
        QCOMPARE(s->learningLanguage(), QStringLiteral("de"));
        s->selectCollection(first);
        s->deleteCollection(en);
        s->deleteCollection(de);
    }

    // A hidden learning box leaves the QML list (collections property) but not collections(), also when it is
    // the selected one (a language that is switched off shows nothing).
    void hiddenBoxes()
    {
        auto *s = CardStore::instance();
        const int first = s->currentCollection();
        const int extra = s->createCollection(QStringLiteral("Hidden one"), QStringLiteral("sv"));
        const int before = s->visibleCollections().size();
        s->setCollectionHidden(extra, true);
        QVERIFY(s->isCollectionHidden(extra));
        QCOMPARE(s->visibleCollections().size(), before - 1);
        QCOMPARE(s->collections().size(), before);          // still there, with its cards
        s->selectCollection(extra);
        QCOMPARE(s->visibleCollections().size(), before - 1); // hidden stays hidden, even when selected
        s->selectCollection(first);
        QCOMPARE(s->visibleCollections().size(), before - 1);
        s->setCollectionHidden(extra, false);
        QCOMPARE(s->visibleCollections().size(), before);
        s->setCollectionHidden(extra, true);
        QVERIFY(s->deleteCollection(extra));                // deleting clears the flag
        QVERIFY(!s->isCollectionHidden(extra));
    }

    // Review: "previous card" undoes the last answer (box, due date, counters) and asks that card again.
    void reviewGoBack()
    {
        auto *s = CardStore::instance();
        const int first = s->currentCollection();
        const int box = s->createCollection(QStringLiteral("Review undo"), QStringLiteral("de"));
        s->selectCollection(box);
        QList<Card> cs;
        for (const char *w : {"eins", "zwei", "drei"}) {
            Card c;
            c.front = QString::fromLatin1(w);
            c.back = QStringLiteral("x");
            cs << c;
        }
        QCOMPARE(s->addCards(cs, QStringLiteral("t")), 3);

        ReviewSession r;
        r.start();
        QCOMPARE(r.total(), 3);
        QVERIFY(!r.canGoBack());
        r.goBack(); // nothing to undo yet
        QCOMPARE(r.remaining(), 3);

        const int a = r.cardId();
        const QDateTime dueA = s->cardById(a)->dueAt;
        r.answer(true);
        QVERIFY(r.canGoBack());
        QCOMPARE(r.correctCount(), 1);
        QCOMPARE(s->cardById(a)->box, 2);
        r.goBack();
        QCOMPARE(r.cardId(), a);
        QCOMPARE(r.correctCount(), 0);
        QCOMPARE(r.remaining(), 3);
        QCOMPARE(s->cardById(a)->box, 1);
        QCOMPARE(s->cardById(a)->dueAt, dueA);
        QCOMPARE(s->cardById(a)->reviews, 0);
        QVERIFY(!r.canGoBack());

        // a wrong answer is undone too, also after the last card (summary page)
        r.answer(false);
        QCOMPARE(r.wrongCount(), 1);
        r.answer(true);
        r.answer(true);
        QVERIFY(r.finished());
        r.goBack();
        QVERIFY(r.hasCard() && !r.finished());
        QCOMPARE(r.correctCount(), 1);
        r.goBack();
        r.goBack();
        QCOMPARE(r.cardId(), a);
        QCOMPARE(r.wrongCount(), 0);
        QCOMPARE(s->cardById(a)->dueAt, dueA);
        QCOMPARE(s->cardById(a)->lapses, 0);

        s->selectCollection(first);
        QVERIFY(s->deleteCollection(box));
    }

    // Swedish is a learning language of its own; an unknown language falls back to German.
    void swedishBox()
    {
        auto *s = CardStore::instance();
        const int first = s->currentCollection();
        const int sv = s->createCollection(QStringLiteral("Svenska A1"), QStringLiteral("sv"));
        const int odd = s->createCollection(QStringLiteral("Unknown"), QStringLiteral("xx"));
        s->selectCollection(sv);
        QCOMPARE(s->learningLanguage(), QStringLiteral("sv"));
        QSettings().setValue(QStringLiteral("translation/target"), QStringLiteral("fa"));
        QCOMPARE(s->meaningLanguage(), QStringLiteral("fa"));
        s->setMeaningLanguage(QStringLiteral("sv")); // never the language being learned
        QCOMPARE(s->meaningLanguage(), QStringLiteral("fa"));
        s->setMeaningLanguage(QStringLiteral("de"));
        QCOMPARE(s->meaningLanguage(), QStringLiteral("de"));
        s->selectCollection(odd);
        QCOMPARE(s->learningLanguage(), QStringLiteral("de"));
        s->selectCollection(first);
        s->deleteCollection(sv);
        s->deleteCollection(odd);
    }

    // Meaning language per learning box; never the learning language itself.
    void meaningLanguagePerBox()
    {
        auto *s = CardStore::instance();
        const int first = s->currentCollection();
        QSettings().setValue(QStringLiteral("translation/target"), QStringLiteral("en"));
        QCOMPARE(s->meaningLanguage(), QStringLiteral("en")); // German box: the Settings default
        const int en = s->createCollection(QStringLiteral("English B1"), QStringLiteral("en"));
        const int enDe = s->createCollection(QStringLiteral("English for Germans"), QStringLiteral("en"), QStringLiteral("de"));
        s->selectCollection(en);
        QCOMPARE(s->meaningLanguage(), QStringLiteral("fa"));  // English box: Persian by default
        s->setMeaningLanguage(QStringLiteral("en"));             // not the learning language
        QCOMPARE(s->meaningLanguage(), QStringLiteral("fa"));
        s->setMeaningLanguage(QStringLiteral("de"));
        QCOMPARE(s->meaningLanguage(), QStringLiteral("de"));
        s->selectCollection(enDe);
        QCOMPARE(s->meaningLanguage(), QStringLiteral("de"));
        s->selectCollection(first);
        s->setMeaningLanguage(QStringLiteral("fa"));
        QCOMPARE(s->meaningLanguage(), QStringLiteral("fa"));    // stored, the default no longer matters
        // Regression: a box without a stored choice, whose default already equals the new choice,
        // must still store it and notify (Settings writes the default first, then the box).
        const int fresh = s->createCollection(QStringLiteral("Fresh"));
        s->selectCollection(fresh);
        QSettings().setValue(QStringLiteral("translation/target"), QStringLiteral("en"));
        QCOMPARE(s->meaningLanguage(), QStringLiteral("en")); // from the default
        QSignalSpy spy(s, &CardStore::changed);
        s->setMeaningLanguage(QStringLiteral("en"));
        QCOMPARE(spy.count(), 1);
        QSettings().setValue(QStringLiteral("translation/target"), QStringLiteral("fa"));
        QCOMPARE(s->meaningLanguage(), QStringLiteral("en")); // stored now, not the default
        s->selectCollection(first);
        s->deleteCollection(fresh);
        QSettings().remove(QStringLiteral("translation/target"));
        s->deleteCollection(en);
        s->deleteCollection(enDe);
    }

    // The review direction is remembered per learning box.
    void reviewDirectionPerLearningBox()
    {
        auto *s = CardStore::instance();
        const int first = s->currentCollection();
        QCOMPARE(s->reviewDirection(), QStringLiteral("german")); // default
        s->setReviewDirection(QStringLiteral("meaning"));
        QCOMPARE(s->reviewDirection(), QStringLiteral("meaning"));
        const int other = s->createCollection(QStringLiteral("Direction test"));
        s->selectCollection(other);
        QCOMPARE(s->reviewDirection(), QStringLiteral("german"));
        s->setReviewDirection(QStringLiteral("mixed"));
        s->setReviewDirection(QStringLiteral("nonsense")); // unknown -> German first
        QCOMPARE(s->reviewDirection(), QStringLiteral("german"));
        s->setReviewDirection(QStringLiteral("mixed"));
        s->selectCollection(first);
        QCOMPARE(s->reviewDirection(), QStringLiteral("meaning"));
        s->selectCollection(other);
        QCOMPARE(s->reviewDirection(), QStringLiteral("mixed"));
        s->selectCollection(first);
        s->setReviewDirection(QStringLiteral("german"));
        s->deleteCollection(other);
    }

    void pictureLifecycle()
    {
        auto *s = CardStore::instance();
        const QString first = s->importImage(QUrl::fromLocalFile(makePhoto(QStringLiteral("lb_a.png"))));
        QVERIFY2(!first.isEmpty(), qPrintable(s->lastError()));
        QVERIFY(s->imageUrl(first).isLocalFile());
        QVERIFY(s->imageUrl(QStringLiteral("../evil.jpg")).isEmpty()); // no path traversal

        const int id = s->addCard(QStringLiteral("der Baum"), QStringLiteral("درخت"), QString(), first);
        QVERIFY(id > 0);
        QCOMPARE(s->cardById(id)->image, first);
        QCOMPARE(imageFiles(), 1);

        // discardImage must not delete a picture a card still uses
        s->discardImage(first);
        QCOMPARE(imageFiles(), 1);

        // replacing the picture deletes the old file
        const QString second = s->importImage(QUrl::fromLocalFile(makePhoto(QStringLiteral("lb_b.png"))));
        QVERIFY(s->updateCard(id, QStringLiteral("der Baum"), QStringLiteral("درخت"), QString(), second));
        QVERIFY(!QFile::exists(imageDir() + u'/' + first));
        QCOMPARE(imageFiles(), 1);

        // deleting the card deletes its picture
        QVERIFY(s->removeCard(id));
        QCOMPARE(imageFiles(), 0);
    }

    void favoritesAndBulkDelete()
    {
        auto *s = CardStore::instance();
        const int before = s->favoriteCount();
        const int a = s->addCard(QStringLiteral("der Stern"), QStringLiteral("ستاره"), QString());
        const int b = s->addCard(QStringLiteral("der Mond"), QStringLiteral("ماه"), QString());
        const int c = s->addCard(QStringLiteral("die Sonne"), QStringLiteral("خورشید"), QString());
        QVERIFY(a > 0 && b > 0 && c > 0);
        QVERIFY(!s->isFavorite(a));
        QSignalSpy spy(s, &CardStore::favoritesChanged);
        QSignalSpy lists(s, &CardStore::changed); // card lists must not be rebuilt for a star
        QVERIFY(s->setFavorite(a, true));
        QVERIFY(s->setFavorite(b, true));
        QCOMPARE(spy.count(), 2);
        QVERIFY(s->setFavorite(b, true)); // unchanged: no signal
        QCOMPARE(spy.count(), 2);
        QCOMPARE(lists.count(), 0);
        QCOMPARE(s->favoriteCount(), before + 2);
        QVERIFY(s->card(a).value(QStringLiteral("favorite")).toBool());
        bool listed = false;
        for (const QVariant &v : s->cardsInBox(1)) {
            const auto m = v.toMap();
            if (m.value(QStringLiteral("id")).toInt() == c)
                QVERIFY(!m.value(QStringLiteral("favorite")).toBool());
            if (m.value(QStringLiteral("id")).toInt() == a)
                listed = m.value(QStringLiteral("favorite")).toBool();
        }
        QVERIFY(listed);
        QSet<int> favIds;
        for (const QVariant &v : s->favorites()) {
            favIds.insert(v.toMap().value(QStringLiteral("id")).toInt());
            const QString lang = v.toMap().value(QStringLiteral("language")).toString();
            QVERIFY(lang == QLatin1String("de") || lang == QLatin1String("en") || lang == QLatin1String("sv"));
        }
        QVERIFY(favIds.contains(a) && favIds.contains(b) && !favIds.contains(c));
        QVERIFY(s->setFavorite(a, false));
        QVERIFY(!s->isFavorite(a));
        QVERIFY(!s->setFavorite(999999, true)); // no such card

        // several at once; one id unknown
        QCOMPARE(s->removeCards({a, b, 999999}), 2);
        QVERIFY(!s->cardById(a) && !s->cardById(b) && s->cardById(c));
        QCOMPARE(s->favoriteCount(), before);
        QVERIFY(s->removeCard(c));
    }

    // Edit card: move or copy a word to another learning box
    void moveAndCopyToOtherBox()
    {
        auto *s = CardStore::instance();
        const int first = s->currentCollection();
        const int other = s->createCollection(QStringLiteral("Other box"), QStringLiteral("de"));
        const int id = s->addCard(QStringLiteral("Kopierwort"), QStringLiteral("copy word"), QStringLiteral("Ein Beispiel."));
        QVERIFY(id >= 0);
        QVERIFY(s->moveCard(id, 3));
        QVERIFY(s->setFavorite(id, true));

        // copy: a fresh card in the other box, the original stays
        const int copy = s->copyToCollection(id, other);
        QVERIFY(copy >= 0 && copy != id);
        QCOMPARE(s->findByFrontIn(first, QStringLiteral("Kopierwort")), id);
        QCOMPARE(s->findByFrontIn(other, QStringLiteral("Kopierwort")), copy);
        QCOMPARE(s->card(copy).value(QStringLiteral("box")).toInt(), 1);
        QCOMPARE(s->card(copy).value(QStringLiteral("back")).toString(), QStringLiteral("copy word"));
        QCOMPARE(s->card(copy).value(QStringLiteral("example")).toString(), QStringLiteral("Ein Beispiel."));
        QVERIFY(!s->isFavorite(copy));
        QCOMPARE(s->card(id).value(QStringLiteral("box")).toInt(), 3);

        // the other box has the word now: neither move nor copy again
        QCOMPARE(s->copyToCollection(id, other), CardStore::kDuplicate);
        QCOMPARE(s->moveToCollection(id, other), CardStore::kDuplicate);
        // same box / unknown card or box
        QCOMPARE(s->moveToCollection(id, first), -1);
        QCOMPARE(s->copyToCollection(id, first), -1);
        QCOMPARE(s->moveToCollection(id, 999999), -1);
        QCOMPARE(s->moveToCollection(999999, other), -1);

        // move: the same card (box 3, star) is in the other box and gone from this one
        QVERIFY(s->removeCard(copy));
        QCOMPARE(s->moveToCollection(id, other), id);
        QCOMPARE(s->findByFrontIn(first, QStringLiteral("Kopierwort")), -1);
        QCOMPARE(s->findByFrontIn(other, QStringLiteral("Kopierwort")), id);
        QCOMPARE(s->card(id).value(QStringLiteral("box")).toInt(), 3);
        QVERIFY(s->isFavorite(id));

        QVERIFY(s->deleteCollection(other)); // its cards go with it
        QCOMPARE(s->currentCollection(), first);
    }

    void rejectsBrokenImage()
    {
        const QString path = QDir::temp().filePath(QStringLiteral("lb_not_an_image.jpg"));
        QFile f(path);
        QVERIFY(f.open(QIODevice::WriteOnly));
        f.write("not a jpeg");
        f.close();
        QVERIFY(CardStore::instance()->importImage(QUrl::fromLocalFile(path)).isEmpty());
        QVERIFY(!CardStore::instance()->lastError().isEmpty());
    }
};

QTEST_MAIN(TstCardStore)
#include "tst_cardstore.moc"
