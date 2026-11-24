import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Controls.Material
import QtQuick.Effects
import LearningBox

Page {
    id: page
    objectName: "settingsPage" // Main hides the gear here
    title: qsTr("Settings")

    // Language of the explanations on this page (shared with the help pages).
    HelpLanguageBar { id: langBar; visible: false }
    LensTexts { id: lensTexts }
    readonly property string lang: langBar.lang
    readonly property bool rtl: lang === "fa"
    // Left in the code: the mirrored layout below turns it into right-aligned text for Persian.
    readonly property int hAlign: Text.AlignLeft
    readonly property var tx: ({
        "en": {
            "lang": "Language of the explanations",
            "app": "App",
            "simple": "Simple",
            "simpleHint": "Leitner flashcards only. Offline, no permissions.",
            "full": "Full",
            "fullHint": "Adds Lens, meanings and example sentences filled in, word packs, pictures and Anki decks.",
            "switchHint": "Switching only shows or hides features. Your cards and progress are kept.",
            "compare": "Compare",
            "translation": "Translation",
            "meaningsIn": "Meanings in “%1” (learning %2) are shown in:",
            "usedFull": "Used for the back of new cards, the review and Lens translations; English and German meanings can be listened to (🔊). ",
            "usedSimple": "Used for the back of new cards and the review; English and German meanings can be listened to (🔊). ",
            "eachBox": "Each learning box keeps its own choice. The help follows it (Persian, else English).",
            "online": "Translate online when connected",
            "simpleOffline": "The Simple app works offline: it uses the meanings on your cards and translations saved earlier.",
            "nowOff": "Now: offline (online is switched off).",
            "nowOn": "Now: online (Google Translate).",
            "nowMaybe": "Now: online when a connection is available (Google Translate).",
            "offlineNote": "Offline, the app uses translations it saved earlier and the word pack's Persian meanings.",
            "saved": "Saved translations: %1",
            "clear": "Clear",
            "lens": "Text recognition (Lens)",
            "onlineOcr": "Online recognition (handwriting)",
            "ocrHint": "Photos are sent to Azure AI Vision for reading. With the free tier (F0) this never costs anything: 5000 photos a month, after that Azure refuses and the offline reader is used. Also used offline or when the service fails.",
            "howKey": "How to get a free key",
            "test": "Test",
            "azure": "Azure Translator (optional)",
            "azureHint": "With your own free Azure key, translations go through Azure first (2 million characters a month; after that Azure refuses and nothing is charged). Without a key, Google and MyMemory are used as before.",
            "azureOn": "Azure is used first; Google and MyMemory are the fallback.",
            "voice": "Azure voice (optional)",
            "voiceHint": "With your own free Azure Speech key (F0: 500,000 characters a month, never charged), words and sentences are read by a natural neural voice. Sentences you heard are saved, so repeating them costs nothing and works offline. Without a key the phone's voice is used.",
            "voiceOn": "The Azure voice is used; the phone's voice is the fallback.",
            "keyboard": "Keyboard",
            "germanKeys": "German / Swedish letter keys (ä ö ü ß · å ä ö)",
            "germanKeysHint": "Shows ä ö ü ß (German) or å ä ö (Swedish) under the text box while you type, for phone keyboards that do not have them.",
            "swedishBoxes": "Swedish learning boxes in the box list",
            "swedishBoxesHint": "Shows your Swedish learning boxes (A1, A2 and your own) in the box list on the home page. Switching off hides all of them; their cards and progress are kept.",
            "germanBoxes": "German learning boxes in the box list",
            "germanBoxesHint": "Shows your German learning boxes (levels A1 to C1, the complete word lists, the “Alltag” everyday-conversation box and your own) in the box list on the home page. Switching off hides all of them; their cards and progress are kept.",
            "englishBoxes": "English learning boxes in the box list",
            "englishBoxesHint": "Shows your English learning boxes (A1 levels and your own) in the box list on the home page. Switching off hides all of them; their cards and progress are kept.",
        },
        "fa": {
            "lang": "زبان توضیحات",
            "app": "برنامه",
            "simple": "ساده",
            "simpleHint": "فقط کارت‌های لایتنر. آفلاین و بدون نیاز به مجوز.",
            "full": "کامل",
            "fullHint": "لنز، معنی‌ها و جمله‌های مثال خودکار، بسته‌های واژگان، تصویر و دسته‌های Anki را اضافه می‌کند.",
            "switchHint": "تغییر حالت فقط امکانات را نشان می‌دهد یا پنهان می‌کند. کارت‌ها و پیشرفت شما حفظ می‌شود.",
            "compare": "مقایسه",
            "translation": "ترجمه",
            "meaningsIn": "معنی‌ها در «%1» (یادگیری %2) نمایش داده می‌شوند به:",
            "usedFull": "برای پشت کارت‌های جدید، مرور و ترجمه‌های لنز استفاده می‌شود؛ معنی‌های انگلیسی و آلمانی را می‌توان شنید (🔊). ",
            "usedSimple": "برای پشت کارت‌های جدید و مرور استفاده می‌شود؛ معنی‌های انگلیسی و آلمانی را می‌توان شنید (🔊). ",
            "eachBox": "هر جعبهٔ یادگیری انتخاب خودش را نگه می‌دارد. راهنما از آن پیروی می‌کند (فارسی، وگرنه انگلیسی).",
            "online": "ترجمهٔ آنلاین در صورت اتصال",
            "simpleOffline": "برنامهٔ ساده آفلاین کار می‌کند: از معنی‌های روی کارت‌ها و ترجمه‌های ذخیره‌شدهٔ قبلی استفاده می‌کند.",
            "nowOff": "اکنون: آفلاین (ترجمهٔ آنلاین خاموش است).",
            "nowOn": "اکنون: آنلاین (Google Translate).",
            "nowMaybe": "اکنون: آنلاین در صورت وجود اتصال (Google Translate).",
            "offlineNote": "در حالت آفلاین، برنامه از ترجمه‌های ذخیره‌شدهٔ قبلی و معنی‌های فارسی بستهٔ واژگان استفاده می‌کند.",
            "saved": "ترجمه‌های ذخیره‌شده: %1",
            "clear": "پاک کردن",
            "lens": "تشخیص متن (لنز)",
            "onlineOcr": "تشخیص آنلاین (دست‌نویس)",
            "ocrHint": "عکس‌ها برای خواندن به Azure AI Vision فرستاده می‌شوند. با طرح رایگان (F0) هیچ هزینه‌ای ندارد: ۵۰۰۰ عکس در ماه؛ پس از آن Azure نمی‌پذیرد و خواندن آفلاین استفاده می‌شود. در حالت آفلاین یا هنگام خطای سرویس هم همین‌طور.",
            "howKey": "راهنمای گرفتن کلید رایگان",
            "test": "آزمایش",
            "azure": "Azure Translator (اختیاری)",
            "azureHint": "اگر کلید رایگان Azure خودتان را وارد کنید، ترجمه‌ها ابتدا با Azure انجام می‌شوند (۲ میلیون نویسه در ماه؛ پس از آن Azure نمی‌پذیرد و هزینه‌ای گرفته نمی‌شود). بدون کلید، مثل قبل از Google و MyMemory استفاده می‌شود.",
            "azureOn": "ابتدا از Azure استفاده می‌شود؛ Google و MyMemory جایگزین هستند.",
            "voice": "صدای Azure (اختیاری)",
            "voiceHint": "با کلید رایگان Azure Speech خودتان (F0: ۵۰۰٬۰۰۰ نویسه در ماه، هیچ هزینه‌ای دریافت نمی‌شود)، واژه‌ها و جمله‌ها با صدای طبیعی عصبی خوانده می‌شوند. جمله‌های شنیده‌شده ذخیره می‌شوند، پس تکرارشان هزینه‌ای ندارد و بدون اینترنت هم کار می‌کند. بدون کلید، صدای خود گوشی استفاده می‌شود.",
            "voiceOn": "از صدای Azure استفاده می‌شود؛ صدای گوشی جایگزین است.",
            "keyboard": "صفحه‌کلید",
            "germanKeys": "کلیدهای حروف آلمانی و سوئدی (ä ö ü ß · å ä ö)",
            "germanKeysHint": "هنگام تایپ، ä ö ü ß (آلمانی) یا å ä ö (سوئدی) را زیر کادر متن نشان می‌دهد؛ برای صفحه‌کلیدهایی که این حروف را ندارند.",
            "swedishBoxes": "جعبه‌های یادگیری سوئدی در فهرست جعبه‌ها",
            "swedishBoxesHint": "جعبه‌های یادگیری سوئدی شما (A1، A2 و جعبه‌های خودتان) را در فهرست جعبه‌های صفحه اصلی نشان می‌دهد. با خاموش کردن، همهٔ آن‌ها پنهان می‌شوند؛ کارت‌ها و پیشرفت شما می‌ماند.",
            "germanBoxes": "جعبه‌های یادگیری آلمانی در فهرست جعبه‌ها",
            "germanBoxesHint": "جعبه‌های یادگیری آلمانی شما (سطح‌های A1 تا C1، فهرست‌های کامل واژگان، جعبهٔ «Alltag» برای مکالمهٔ روزمره و جعبه‌های خودتان) را در فهرست جعبه‌های صفحه اصلی نشان می‌دهد. با خاموش کردن، همهٔ آن‌ها پنهان می‌شوند؛ کارت‌ها و پیشرفت شما می‌ماند.",
            "englishBoxes": "جعبه‌های یادگیری انگلیسی در فهرست جعبه‌ها",
            "englishBoxesHint": "جعبه‌های یادگیری انگلیسی شما (سطح A1 و جعبه‌های خودتان) را در فهرست جعبه‌های صفحه اصلی نشان می‌دهد. با خاموش کردن، همهٔ آن‌ها پنهان می‌شوند؛ کارت‌ها و پیشرفت شما می‌ماند.",
        },
        "de": {
            "lang": "Sprache der Erklärungen",
            "app": "App",
            "simple": "Einfach",
            "simpleHint": "Nur Leitner-Karteikarten. Offline, keine Berechtigungen.",
            "full": "Voll",
            "fullHint": "Fügt Lens, ausgefüllte Bedeutungen und Beispielsätze, Wortpakete, Bilder und Anki-Decks hinzu.",
            "switchHint": "Das Umschalten zeigt oder verbirgt nur Funktionen. Deine Karten und dein Fortschritt bleiben erhalten.",
            "compare": "Vergleichen",
            "translation": "Übersetzung",
            "meaningsIn": "Bedeutungen in „%1“ (Lernsprache: %2) werden angezeigt auf:",
            "usedFull": "Wird für die Rückseite neuer Karten, die Wiederholung und Lens-Übersetzungen verwendet; englische und deutsche Bedeutungen kann man anhören (🔊). ",
            "usedSimple": "Wird für die Rückseite neuer Karten und die Wiederholung verwendet; englische und deutsche Bedeutungen kann man anhören (🔊). ",
            "eachBox": "Jede Lernbox merkt sich ihre eigene Wahl. Die Hilfe folgt ihr (Persisch, sonst Englisch).",
            "online": "Online übersetzen, wenn verbunden",
            "simpleOffline": "Die einfache App arbeitet offline: Sie nutzt die Bedeutungen auf deinen Karten und früher gespeicherte Übersetzungen.",
            "nowOff": "Jetzt: offline (Online ist ausgeschaltet).",
            "nowOn": "Jetzt: online (Google Translate).",
            "nowMaybe": "Jetzt: online, sobald eine Verbindung besteht (Google Translate).",
            "offlineNote": "Offline nutzt die App früher gespeicherte Übersetzungen und die persischen Bedeutungen des Wortpakets.",
            "saved": "Gespeicherte Übersetzungen: %1",
            "clear": "Löschen",
            "lens": "Texterkennung (Lens)",
            "onlineOcr": "Online-Erkennung (Handschrift)",
            "ocrHint": "Fotos werden zum Lesen an Azure AI Vision gesendet. Mit dem kostenlosen Tarif (F0) entstehen nie Kosten: 5000 Fotos pro Monat, danach lehnt Azure ab und der Offline-Leser wird verwendet. Er wird auch offline oder bei Dienstfehlern verwendet.",
            "howKey": "So bekommst du einen kostenlosen Schlüssel",
            "test": "Testen",
            "azure": "Azure Translator (optional)",
            "azureHint": "Mit deinem eigenen kostenlosen Azure-Schlüssel wird zuerst Azure verwendet (2 Millionen Zeichen pro Monat; danach lehnt Azure ab, es entstehen keine Kosten). Ohne Schlüssel werden Google und MyMemory wie bisher verwendet.",
            "azureOn": "Azure wird zuerst verwendet; Google und MyMemory sind der Ersatz.",
            "voice": "Azure-Stimme (optional)",
            "voiceHint": "Mit deinem eigenen kostenlosen Azure-Speech-Schlüssel (F0: 500.000 Zeichen pro Monat, es entstehen keine Kosten) werden Wörter und Sätze mit einer natürlichen neuronalen Stimme gelesen. Gehörte Sätze werden gespeichert, Wiederholen kostet nichts und geht auch offline. Ohne Schlüssel wird die Stimme des Telefons verwendet.",
            "voiceOn": "Die Azure-Stimme wird verwendet; die Stimme des Telefons ist der Ersatz.",
            "keyboard": "Tastatur",
            "germanKeys": "Tasten für deutsche / schwedische Buchstaben (ä ö ü ß · å ä ö)",
            "germanKeysHint": "Zeigt ä ö ü ß (Deutsch) oder å ä ö (Schwedisch) unter dem Textfeld, wenn du tippst – für Handy-Tastaturen ohne diese Buchstaben.",
            "swedishBoxes": "Schwedische Lernboxen in der Box-Liste",
            "swedishBoxesHint": "Zeigt deine schwedischen Lernboxen (A1, A2 und deine eigenen) in der Liste auf der Startseite. Beim Ausschalten werden alle versteckt; Karten und Fortschritt bleiben erhalten.",
            "germanBoxes": "Deutsche Lernboxen in der Box-Liste",
            "germanBoxesHint": "Zeigt deine deutschen Lernboxen (Niveaus A1 bis C1, die vollständigen Wortlisten, die Alltags-Box für Gespräche und deine eigenen) in der Liste auf der Startseite. Beim Ausschalten werden alle versteckt; Karten und Fortschritt bleiben erhalten.",
            "englishBoxes": "Englische Lernboxen in der Box-Liste",
            "englishBoxesHint": "Zeigt deine englischen Lernboxen (A1-Niveaus und deine eigenen) in der Liste auf der Startseite. Beim Ausschalten werden alle versteckt; Karten und Fortschritt bleiben erhalten.",
        },
        "sv": {
            "lang": "Språk för förklaringarna",
            "app": "App",
            "simple": "Enkel",
            "simpleHint": "Bara Leitner-kort. Offline, inga behörigheter.",
            "full": "Fullständig",
            "fullHint": "Lägger till Lens, ifyllda betydelser och exempelmeningar, ordpaket, bilder och Anki-lekar.",
            "switchHint": "Att byta läge visar eller döljer bara funktioner. Dina kort och dina framsteg behålls.",
            "compare": "Jämför",
            "translation": "Översättning",
            "meaningsIn": "Betydelser i ”%1” (inlärningsspråk: %2) visas på:",
            "usedFull": "Används för baksidan av nya kort, repetitionen och Lens-översättningar; engelska och tyska betydelser kan lyssnas på (🔊). ",
            "usedSimple": "Används för baksidan av nya kort och repetitionen; engelska och tyska betydelser kan lyssnas på (🔊). ",
            "eachBox": "Varje inlärningslåda kommer ihåg sitt eget val. Hjälpen följer det (persiska, annars engelska).",
            "online": "Översätt online när du är ansluten",
            "simpleOffline": "Den enkla appen fungerar offline: den använder betydelserna på dina kort och tidigare sparade översättningar.",
            "nowOff": "Just nu: offline (online är avstängt).",
            "nowOn": "Just nu: online (Google Translate).",
            "nowMaybe": "Just nu: online när en anslutning finns (Google Translate).",
            "offlineNote": "Offline använder appen tidigare sparade översättningar och ordpaketets persiska betydelser.",
            "saved": "Sparade översättningar: %1",
            "clear": "Rensa",
            "lens": "Textigenkänning (Lens)",
            "onlineOcr": "Igenkänning online (handskrift)",
            "ocrHint": "Foton skickas till Azure AI Vision för att läsas. Med den gratis nivån (F0) kostar det aldrig något: 5000 foton i månaden, därefter vägrar Azure och den offline-läsaren används. Den används också offline eller när tjänsten misslyckas.",
            "howKey": "Så får du en gratis nyckel",
            "test": "Testa",
            "azure": "Azure Translator (valfritt)",
            "azureHint": "Med din egen gratis Azure-nyckel går översättningarna först via Azure (2 miljoner tecken i månaden; därefter vägrar Azure och inget debiteras). Utan nyckel används Google och MyMemory som förut.",
            "azureOn": "Azure används först; Google och MyMemory är reserv.",
            "voice": "Azure-röst (valfritt)",
            "voiceHint": "Med din egen gratis Azure Speech-nyckel (F0: 500 000 tecken i månaden, inget debiteras) läses ord och meningar upp av en naturlig neural röst. Hörda meningar sparas, så att upprepa dem kostar inget och fungerar offline. Utan nyckel används telefonens röst.",
            "voiceOn": "Azure-rösten används; telefonens röst är reserv.",
            "keyboard": "Tangentbord",
            "germanKeys": "Tangenter för tyska / svenska bokstäver (ä ö ü ß · å ä ö)",
            "germanKeysHint": "Visar ä ö ü ß (tyska) eller å ä ö (svenska) under textfältet medan du skriver, för mobiltangentbord som saknar dem.",
            "swedishBoxes": "Svenska inlärningslådor i låd-listan",
            "swedishBoxesHint": "Visar dina svenska inlärningslådor (A1, A2 och dina egna) i listan på startsidan. När du stänger av döljs alla; deras kort och framsteg behålls.",
            "germanBoxes": "Tyska inlärningslådor i låd-listan",
            "germanBoxesHint": "Visar dina tyska inlärningslådor (nivåerna A1 till C1, de kompletta ordlistorna, vardagslådan ”Alltag” för samtal och dina egna) i listan på startsidan. När du stänger av döljs alla; deras kort och framsteg behålls.",
            "englishBoxes": "Engelska inlärningslådor i låd-listan",
            "englishBoxesHint": "Visar dina engelska inlärningslådor (A1-nivåerna och dina egna) i listan på startsidan. När du stänger av döljs alla; deras kort och framsteg behålls.",
        }
    })
    function tr2(key) { return (tx[lang] && tx[lang][key]) || tx.en[key] }

    ScrollView {
        anchors.fill: parent
        contentWidth: availableWidth

        ColumnLayout {
            width: parent.width
            spacing: 8
            LayoutMirroring.enabled: page.rtl
            LayoutMirroring.childrenInherit: true

            Item { Layout.preferredHeight: 4 }

            // ---------- A1 / A2 learning boxes in the box list ----------
            WrapSwitch {
                Layout.fillWidth: true
                visible: AppMode.full
                text: page.tr2("germanBoxes")
                checked: LevelPacks.germanBoxes
                onToggled: LevelPacks.germanBoxes = checked
            }
            HintLabel {
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                visible: AppMode.full
                horizontalAlignment: page.hAlign
                text: page.tr2("germanBoxesHint")
            }
            WrapSwitch {
                Layout.fillWidth: true
                visible: AppMode.full
                text: page.tr2("swedishBoxes")
                checked: LevelPacks.swedishBoxes
                onToggled: LevelPacks.swedishBoxes = checked
            }
            HintLabel {
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                visible: AppMode.full
                horizontalAlignment: page.hAlign
                text: page.tr2("swedishBoxesHint")
            }
            WrapSwitch {
                Layout.fillWidth: true
                visible: AppMode.full
                text: page.tr2("englishBoxes")
                checked: LevelPacks.englishBoxes
                onToggled: LevelPacks.englishBoxes = checked
            }
            HintLabel {
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                visible: AppMode.full
                horizontalAlignment: page.hAlign
                text: page.tr2("englishBoxesHint")
            }

            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                horizontalAlignment: page.hAlign
                text: page.tr2("lang")
                font.bold: true
            }
            HelpLanguageBar {
                Layout.leftMargin: 8
                Layout.bottomMargin: 8
            }

            // ---------- app mode ----------
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                text: page.tr2("app")
                font.pixelSize: 16
                font.bold: true
            }
            // checkable: false - the dot always shows the stored mode (see the language choice below)
            RadioButton {
                Layout.leftMargin: 8
                checkable: false
                text: page.tr2("simple")
                checked: !AppMode.full
                onClicked: AppMode.mode = "simple"
            }
            HintLabel {
                Layout.leftMargin: 56
                Layout.rightMargin: 16
                Layout.topMargin: -12
                horizontalAlignment: page.hAlign
                text: page.tr2("simpleHint")
            }
            RadioButton {
                Layout.leftMargin: 8
                checkable: false
                text: page.tr2("full")
                checked: AppMode.full
                onClicked: AppMode.mode = "full"
            }
            HintLabel {
                Layout.leftMargin: 56
                Layout.rightMargin: 16
                Layout.topMargin: -12
                horizontalAlignment: page.hAlign
                text: page.tr2("fullHint")
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                HintLabel { horizontalAlignment: page.hAlign; text: page.tr2("switchHint") }
                Button {
                    flat: true
                    text: page.tr2("compare")
                    onClicked: compareDialog.open()
                }
            }

            // ---------- translation ----------
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                text: page.tr2("translation")
                font.pixelSize: 16
                font.bold: true
            }
            HintLabel {
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                horizontalAlignment: page.hAlign
                text: page.tr2("meaningsIn").arg(CardStore.currentCollectionName)
                      .arg(CardStore.learningLanguage === "en" ? "English" : CardStore.learningLanguage === "sv" ? "Svenska" : "Deutsch")
            }
            // Every language except the one being learned. Not checkable by itself: the dot always
            // shows the stored choice (a clicked, checkable radio keeps its own state and drifts).
            Repeater {
                model: [ { code: "fa", label: "فارسی  (Persian)" }, { code: "en", label: "English" }, { code: "de", label: "Deutsch  (German)" } ]
                    .filter(o => o.code !== CardStore.learningLanguage)
                delegate: RadioButton {
                    required property var modelData
                    Layout.leftMargin: 8
                    checkable: false
                    text: modelData.label
                    checked: Translator.meaningLanguage === modelData.code
                    onClicked: Translator.targetLanguage = modelData.code
                }
            }
            HintLabel {
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                horizontalAlignment: page.hAlign
                text: (AppMode.full ? page.tr2("usedFull") : page.tr2("usedSimple")) + page.tr2("eachBox")
            }

            WrapSwitch {
                Layout.fillWidth: true
                visible: AppMode.full
                text: page.tr2("online")
                checked: Translator.onlineEnabled
                onToggled: Translator.onlineEnabled = checked
            }
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.7
                horizontalAlignment: page.hAlign
                text: {
                    if (!AppMode.full)
                        return page.tr2("simpleOffline")
                    const now = !Translator.onlineEnabled
                              ? page.tr2("nowOff")
                              : Translator.networkAvailable
                                ? page.tr2("nowOn")
                                : page.tr2("nowMaybe")
                    return now + " " + page.tr2("offlineNote")
                }
            }
            RowLayout {
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Label {
                    textFormat: Text.PlainText
                    Layout.fillWidth: true
                    text: page.tr2("saved").arg(Translator.savedCount)
                }
                Button {
                    flat: true
                    enabled: Translator.savedCount > 0
                    text: page.tr2("clear")
                    onClicked: Translator.clearSaved()
                }
            }

            // ---------- Azure Translator (optional key) ----------
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                Layout.topMargin: 12
                visible: AppMode.full
                text: page.tr2("azure")
                font.pixelSize: 16
                font.bold: true
            }
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.7
                visible: AppMode.full
                horizontalAlignment: page.hAlign
                text: Translator.azureConfigured ? page.tr2("azureOn") : page.tr2("azureHint")
            }
            RowLayout {
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                visible: AppMode.full
                TextField {
                    id: azureKeyField
                    Layout.fillWidth: true
                    placeholderText: qsTr("Key (KEY 1)")
                    text: Translator.azureKey
                    echoMode: showAzureKey.checked ? TextInput.Normal : TextInput.Password
                    inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhSensitiveData
                    onEditingFinished: Translator.azureKey = text
                }
                ToolButton {
                    id: showAzureKey
                    checkable: true
                    text: checked ? "\u25CE" : "\u25C9"
                    ToolTip.visible: pressed
                    ToolTip.text: checked ? qsTr("Hide key") : qsTr("Show key")
                }
            }
            TextField {
                id: azureRegionField
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                visible: AppMode.full
                placeholderText: qsTr("Location / region, e.g. swedencentral")
                text: Translator.azureRegion
                inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhLatinOnly
                onEditingFinished: Translator.azureRegion = text
            }
            Flow { // wraps: the German button texts do not fit side by side on a phone
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                visible: AppMode.full
                spacing: 8
                Button {
                    text: Translator.azureTesting ? qsTr("Testing\u2026") : page.tr2("test")
                    enabled: !Translator.azureTesting && azureKeyField.text.trim() !== ""
                    onClicked: {
                        Translator.azureKey = azureKeyField.text
                        Translator.azureRegion = azureRegionField.text
                        azureResult.text = ""
                        Translator.testAzure()
                    }
                }
                Button {
                    flat: true
                    text: page.tr2("howKey")
                    onClicked: Qt.openUrlExternally("https://portal.azure.com/#create/Microsoft.CognitiveServicesTextTranslation")
                }
            }
            Label {
                textFormat: Text.PlainText
                id: azureResult
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                visible: AppMode.full && text !== ""
                wrapMode: Text.WordWrap
                property bool ok: false
                color: ok ? Material.color(Material.Green) : Material.color(Material.Red)
                Connections {
                    target: Translator
                    function onAzureTested(ok, message) {
                        azureResult.ok = ok
                        azureResult.text = (ok ? "\u2713 " : "\u2717 ") + message
                    }
                }
            }

            // ---------- Azure voice (optional Speech key) ----------
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                Layout.topMargin: 12
                visible: AppMode.full
                text: page.tr2("voice")
                font.pixelSize: 16
                font.bold: true
            }
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.7
                visible: AppMode.full
                horizontalAlignment: page.hAlign
                text: Speaker.cloudConfigured ? page.tr2("voiceOn") : page.tr2("voiceHint")
            }
            RowLayout {
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                visible: AppMode.full
                TextField {
                    id: voiceKeyField
                    Layout.fillWidth: true
                    placeholderText: qsTr("Key (KEY 1)")
                    text: Speaker.cloudKey
                    echoMode: showVoiceKey.checked ? TextInput.Normal : TextInput.Password
                    inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhSensitiveData
                    onEditingFinished: Speaker.cloudKey = text
                }
                ToolButton {
                    id: showVoiceKey
                    checkable: true
                    text: checked ? "\u25CE" : "\u25C9"
                    ToolTip.visible: pressed
                    ToolTip.text: checked ? qsTr("Hide key") : qsTr("Show key")
                }
            }
            TextField {
                id: voiceRegionField
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                visible: AppMode.full
                placeholderText: qsTr("Location / region, e.g. swedencentral")
                text: Speaker.cloudRegion
                inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhLatinOnly
                onEditingFinished: Speaker.cloudRegion = text
            }
            Flow {
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                visible: AppMode.full
                spacing: 8
                Button {
                    text: Speaker.cloudTesting ? qsTr("Testing\u2026") : page.tr2("test")
                    enabled: !Speaker.cloudTesting && voiceKeyField.text.trim() !== "" && voiceRegionField.text.trim() !== ""
                    onClicked: {
                        Speaker.cloudKey = voiceKeyField.text
                        Speaker.cloudRegion = voiceRegionField.text
                        voiceResult.text = ""
                        Speaker.testCloud()
                    }
                }
                Button {
                    flat: true
                    text: page.tr2("howKey")
                    onClicked: Qt.openUrlExternally("https://portal.azure.com/#create/Microsoft.CognitiveServicesSpeechServices")
                }
            }
            Label {
                textFormat: Text.PlainText
                id: voiceResult
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                visible: AppMode.full && text !== ""
                wrapMode: Text.WordWrap
                property bool ok: false
                color: ok ? Material.color(Material.Green) : Material.color(Material.Red)
                Connections {
                    target: Speaker
                    function onCloudTested(ok, message) {
                        voiceResult.ok = ok
                        voiceResult.text = (ok ? "\u2713 " : "\u2717 ") + message
                    }
                }
            }

            // ---------- text recognition (Lens) ----------
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                Layout.topMargin: 12
                visible: AppMode.full
                text: page.tr2("lens")
                font.pixelSize: 16
                font.bold: true
            }
            WrapSwitch {
                Layout.fillWidth: true
                visible: AppMode.full
                text: lensTexts.t("setLens", page.lang)
                checked: AppMode.lensEnabled
                onToggled: AppMode.lensEnabled = checked
            }
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.7
                visible: AppMode.full
                horizontalAlignment: page.hAlign
                text: lensTexts.t("setLensHint", page.lang)
            }
            WrapSwitch {
                Layout.fillWidth: true
                visible: AppMode.full
                text: page.tr2("onlineOcr")
                checked: CloudOcr.enabled
                onToggled: CloudOcr.enabled = checked
            }
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.7
                visible: AppMode.full
                horizontalAlignment: page.hAlign
                text: page.tr2("ocrHint")
            }
            TextField {
                id: endpointField
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                visible: AppMode.full && CloudOcr.enabled
                placeholderText: qsTr("Endpoint, e.g. https://my-vision.cognitiveservices.azure.com/")
                text: CloudOcr.endpoint
                inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                onEditingFinished: CloudOcr.endpoint = text
            }
            RowLayout {
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                visible: AppMode.full && CloudOcr.enabled
                TextField {
                    id: keyField
                    Layout.fillWidth: true
                    placeholderText: qsTr("Key (KEY 1)")
                    text: CloudOcr.apiKey
                    echoMode: showKey.checked ? TextInput.Normal : TextInput.Password
                    inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhSensitiveData
                    onEditingFinished: CloudOcr.apiKey = text
                }
                ToolButton {
                    id: showKey
                    checkable: true
                    text: checked ? "\u25CE" : "\u25C9"
                    ToolTip.visible: pressed
                    ToolTip.text: checked ? qsTr("Hide key") : qsTr("Show key")
                }
            }
            Flow { // wraps: the German button texts do not fit side by side on a phone
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                visible: AppMode.full && CloudOcr.enabled
                spacing: 8
                Button {
                    text: CloudOcr.testing ? qsTr("Testing\u2026") : page.tr2("test")
                    enabled: !CloudOcr.testing && keyField.text.trim() !== "" && endpointField.text.trim() !== ""
                    onClicked: {
                        CloudOcr.endpoint = endpointField.text
                        CloudOcr.apiKey = keyField.text
                        keyResult.text = ""
                        CloudOcr.testKey()
                    }
                }
                Button {
                    flat: true
                    text: page.tr2("howKey")
                    onClicked: Qt.openUrlExternally("https://portal.azure.com/#create/Microsoft.CognitiveServicesComputerVision")
                }
            }
            Label {
                textFormat: Text.PlainText
                id: keyResult
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                visible: AppMode.full && CloudOcr.enabled && text !== ""
                wrapMode: Text.WordWrap
                property bool ok: false
                color: ok ? Material.color(Material.Green) : Material.color(Material.Red)
                Connections {
                    target: CloudOcr
                    function onKeyTested(ok, message) {
                        keyResult.ok = ok
                        keyResult.text = (ok ? "\u2713 " : "\u2717 ") + message
                    }
                }
            }

            // ---------- keyboard ----------
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                Layout.topMargin: 12
                text: page.tr2("keyboard")
                font.pixelSize: 16
                font.bold: true
            }
            WrapSwitch {
                Layout.fillWidth: true
                text: page.tr2("germanKeys")
                checked: KeyboardPrefs.germanKeys
                onToggled: KeyboardPrefs.germanKeys = checked
            }
            HintLabel {
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                horizontalAlignment: page.hAlign
                text: page.tr2("germanKeysHint")
            }

            // Maker's sign, at the very end of the page
            Item {
                id: sign
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.topMargin: 24
                Layout.preferredHeight: width * signImage.implicitHeight / Math.max(1, signImage.implicitWidth)
                Accessible.name: "Maziar, App & Digital Innovation"
                Image {
                    id: signImage
                    anchors.fill: parent
                    source: "../assets/maziar.jpg"
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    visible: false // drawn by the MultiEffect below, with round corners
                }
                Rectangle {
                    id: signMask
                    anchors.fill: parent
                    radius: 22
                    visible: false
                    layer.enabled: true
                }
                MultiEffect {
                    anchors.fill: parent
                    source: signImage
                    maskEnabled: true
                    maskSource: signMask
                }
            }

            Item { Layout.preferredHeight: 16 }
        }
    }

    Dialog {
        id: compareDialog
        title: qsTr("Simple and Full app")
        modal: true
        width: Math.min(360, page.width - 16)
        height: Math.min(implicitHeight, page.height - 16)
        x: (page.width - width) / 2
        y: Math.max(8, (page.height - height) / 2)
        standardButtons: Dialog.Close
        contentItem: Flickable {
            implicitHeight: compareGrid.implicitHeight
            contentHeight: compareGrid.implicitHeight
            clip: true
            ModeComparison { id: compareGrid; width: parent.width }
        }
    }
}
