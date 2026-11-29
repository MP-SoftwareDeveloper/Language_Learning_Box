import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Controls.Material
import QtQuick.Dialogs
import LearningBox

// Add a new card (cardId < 0) or edit an existing one.
Page {
    id: page
    property int cardId: -1
    readonly property bool isNew: cardId < 0
    property var original: ({})
    // Picture file name as it will be saved; "" = no picture.
    property string image: ""
    property bool saved: false
    // Prefill for a new card (e.g. text picked with the camera)
    property string initialFront: ""
    property string initialBack: ""
    property string initialExample: ""
    // Box a new card starts in (1..5, 6 = Learned); e.g. preset by the Box page's "+"
    property int initialBox: 1

    // ---- Suggestions while typing a new card ----
    // Word list (word pack), meaning filled in automatically (word pack for Persian, saved or
    // online translation) and example sentences (word pack + Tatoeba when online).
    readonly property string typed: (frontField.text + frontField.preeditText).trim()
    property bool backAuto: true        // back is empty or was filled by the app: keep filling it
    property bool settingBack: false
    property int meaningRequest: -1
    property string meaningFor: ""
    property var wordSuggestions: []
    property bool pickedWord: false
    // Editing an existing card: suggestions appear once the person types in the front field (not when the
    // page opens with the saved word).
    property bool frontEdited: false
    readonly property bool suggesting: AppMode.full && (isNew || frontEdited)
    // New card, or an existing card whose word was changed: the same lookups as for a new card (meaning,
    // article, forms, examples). The old meaning and example are replaced as long as the person has not
    // edited them by hand (see the front field).
    readonly property bool live: isNew || frontEdited
    property bool exampleAuto: true     // example field is empty or was filled from the suggestions
    property bool settingExample: false
    function setExample(t) { settingExample = true; exampleField.text = t; settingExample = false }

    // Article and plural of a single German noun (Wiktionary, saved for offline use): the article goes in
    // front of the word, "Pl. die Hunde" on its own line at the end of the back.
    // From the shared WordLookup (the same as in the Dictionary): article and forms of the word in the box
    readonly property string plural: wordInfo.forms        // grammar lines: "Pl. Hunde" (or "Sg. der Hund"), "Mask. ...", "Fem. ..."
    readonly property string articleFront: wordInfo.front  // "der Hund": applied when the card is saved, never typed into the field
    // Front of the card as it will be saved: the article is added for a single noun typed without one
    readonly property string cardFront: {
        const t = frontField.text.trim()
        if (live && articleFront !== "" && !/^(der|die|das)\s/i.test(t)
                && articleFront.replace(/^(der|die|das)\s+/i, "").toLowerCase() === t.toLowerCase())
            return articleFront
        return frontField.text
    }
    function withoutPlural(t) { return t.replace(/(\n?(Pl\.|Plural|Sg\.|Singular|Mask\.|Fem\.|Partizip II)[^\n]*)+$/, "") }
    function setBack(t) {
        t = t.replace(/\s*·\s*Pl\./, "\nPlural")   // word-pack meanings keep the plural on the same line
        const forms = wordInfo.forms   // read from the lookup itself: `plural` may not have followed yet
        if (forms !== "") {
            t = withoutPlural(t)   // the online forms (Mask./Fem./Pl.) replace the word pack's plural
            t = t.trim() !== "" ? t + "\n" + forms : forms   // also without a meaning yet: the lines get their 🔊
        }
        settingBack = true; backField.text = t; settingBack = false
    }

    onTypedChanged: {
        if (!live || !AppMode.full) // Simple app: no suggestions
            return
        if (pickedWord) {
            pickedWord = false
            wordSuggestions = []
        } else {
            // The word pack is German: no pack suggestions in English learning boxes
            wordSuggestions = typed.length >= 2 && CardStore.learningLanguage === "de" ? WordPacks.suggest(typed, 5) : []
        }
        suggestTimer.restart()
    }
    Timer {
        id: suggestTimer
        interval: 700 // wait until typing pauses
        onTriggered: page.fillMeaning()
    }

    function pickWord(s) {
        pickedWord = true
        frontField.text = s.word ?? s.front   // the word only: the article is shown below ("Saved as")
        wordSuggestions = []
        if (backAuto && Translator.meaningLanguage === "fa" && s.back)
            setBack(s.back)
        if (exampleAuto && s.example)
            setExample(s.example)
        suggestTimer.restart()
    }
    function fillMeaning() {
        if (!live || !backAuto)
            return
        // An ambiguous spelling (Berichten: noun or verb) is translated as the chosen word, see WordLookup
        const w = wordInfo.meaningText !== "" ? wordInfo.meaningText : typed
        meaningRequest = -1
        if (w === "") {
            setBack("")
            return
        }
        if (Translator.meaningLanguage === "fa" && CardStore.learningLanguage === "de") {
            const known = WordPacks.lookup(w)
            if (known.back) {
                setBack(known.back)
                return
            }
        }
        const saved = Translator.saved(w)
        if (saved !== "") {
            setBack(wordInfo.meaningFix(saved))
        } else if (Translator.useOnline) {
            meaningFor = w
            meaningRequest = Translator.translate(w)
        }
    }
    Connections {
        target: Translator
        function onTranslated(requestId, text, alternatives) {
            if (requestId !== page.meaningRequest)
                return
            page.meaningRequest = -1
            if (page.backAuto && wordInfo.meaningText === page.meaningFor && text !== "") {
                const sep = Translator.rightToLeft ? "\u060C " : ", "
                const more = (alternatives ?? []).slice(0, 2).map(a => wordInfo.meaningFix(a))
                const first = wordInfo.meaningFix(text)
                page.setBack(more.length > 0 ? first + sep + more.join(sep) : first)
            }
        }
    }

    // Article, forms, example sentences and the capital letter of the word in the box: one implementation for
    // Add card, the Dictionary and Lens (which opens this page with the word)
    WordLookup {
        id: wordInfo
        word: page.typed
        active: page.live && AppMode.full
        autoPick: page.exampleAuto
        onCapitalise: (text) => {
            const pos = frontField.cursorPosition
            frontField.text = text
            frontField.cursorPosition = Math.min(pos, text.length)
        }
        onExampleChosen: (text, byUser) => {
            if (byUser || page.exampleAuto) {
                page.setExample(text)
                page.exampleAuto = true
            }
        }
    }
    Connections {
        target: wordInfo
        function onFormsChanged() {
            if (page.live && page.backAuto)
                page.setBack(page.withoutPlural(backField.text))
        }
        // The word is now known to be two (noun / verb), or the choice changed: translate the chosen one
        function onMeaningTextChanged() {
            if (page.live && AppMode.full && page.backAuto)
                suggestTimer.restart()
        }
    }

    title: isNew ? qsTr("Add card") : qsTr("Edit card")

    readonly property int duplicateId: {
        // An existing card whose word was not changed is never "a duplicate" of itself, even when another card with
        // the same word exists already (two boxes, a word pack and an own card): it must stay editable.
        if (!isNew && cardFront.trim().toLowerCase() === (original.front ?? "").trim().toLowerCase())
            return -1
        const id = CardStore.findByFront(cardFront)
        return id === cardId ? -1 : id
    }

    Component.onCompleted: {
        if (!isNew) {
            original = CardStore.card(cardId)
            frontField.text = original.front ?? ""
            backField.text = original.back ?? ""
            exampleField.text = original.example ?? ""
            image = original.image ?? ""
            boxChoice.currentIndex = Math.max(0, Math.min(5, (original.box ?? 1) - 1))
        } else if (initialFront !== "") {
            frontField.text = initialFront
            backField.text = initialBack
            exampleField.text = initialExample
            addAnother.checked = false
            backField.forceActiveFocus()
        } else {
            // Only auto-focus for new cards: focusing a field makes Qt query the
            // clipboard, which Android reports with a "pasted from clipboard" toast.
            frontField.forceActiveFocus()
        }
    }

    // Replace the pending picture; a picture picked in this editor but not kept is deleted
    // (CardStore.discardImage never deletes a file that a saved card still uses).
    function setImage(name) {
        if (image !== "" && image !== (original.image ?? ""))
            CardStore.discardImage(image)
        image = name
    }

    // Leaving without saving: drop a newly picked picture.
    StackView.onRemoved: if (!saved && image !== (original.image ?? "")) CardStore.discardImage(image)

    function save() {
        // New card whose word is already in the box: ask instead of creating a duplicate.
        if (isNew && duplicateId >= 0) {
            duplicateDialog.existing = CardStore.card(duplicateId)
            duplicateDialog.open()
            return
        }
        let ok
        if (isNew) {
            const newId = CardStore.addCard(cardFront, backField.text, exampleField.text, image)
            ok = newId >= 0
            // Chosen box other than 1: move it there, scheduled with that box's interval.
            if (ok && boxChoice.currentIndex > 0)
                CardStore.moveCard(newId, boxChoice.currentIndex + 1)
        } else {
            ok = CardStore.updateCard(cardId, cardFront, backField.text, exampleField.text, image)
            // Box changed by hand: move it there, scheduled with that box's interval.
            if (ok && boxChoice.currentIndex + 1 !== Math.min(6, original.box ?? 1))
                CardStore.moveCard(cardId, boxChoice.currentIndex + 1)
        }
        if (!ok)
            return
        finishSave()
    }

    // Move / copy to another learning box (see transfer): what is typed here is saved first, so the card that
    // goes (or is copied) is the one shown. false when it cannot be saved.
    function applyEdits() {
        if (frontField.text.trim() === "" || duplicateId >= 0)
            return false
        const changed = cardFront.trim() !== (original.front ?? "").trim() || backField.text.trim() !== (original.back ?? "").trim()
                        || exampleField.text.trim() !== (original.example ?? "").trim() || image !== (original.image ?? "")
        if (changed) {
            if (!CardStore.updateCard(cardId, cardFront, backField.text, exampleField.text, image))
                return false
            original = CardStore.card(cardId)
        }
        return true
    }

    // The other learning boxes of the box list (the hidden ones are not offered): [{id, label}]; a box of
    // another language is marked with its code
    readonly property var otherBoxes: CardStore.collections
        .filter(b => b.id !== CardStore.currentCollection)
        .map(b => ({ id: b.id,
                     label: b.name + (b.language !== CardStore.learningLanguage ? "  (" + b.language.toUpperCase() + ")" : "") }))
    property string transferError: ""
    // Move the card to the chosen box (the editor closes: it is not in this box any more) or copy it there
    function transfer(copy) {
        const target = otherBoxes[targetBox.currentIndex]
        if (!target)
            return
        transferError = ""
        if (!applyEdits()) {
            transferError = qsTr("Fix the word first: it is empty, or another card already has it.")
            return
        }
        const r = copy ? CardStore.copyToCollection(cardId, target.id) : CardStore.moveToCollection(cardId, target.id)
        if (r === -2) { // CardStore.kDuplicate
            transferError = qsTr("“%1” already has this word.").arg(target.label)
        } else if (r < 0) {
            transferError = copy ? qsTr("The card could not be copied.") : qsTr("The card could not be moved.")
        } else if (copy) {
            savedHint.showText(qsTr("Copied to “%1”").arg(target.label))
        } else {
            saved = true
            page.StackView.view.pop()
        }
    }

    // Overwrite the existing card with what is typed here. Its box and review history stay;
    // an empty field or no new picture keeps the existing value.
    function updateExisting() {
        const e = duplicateDialog.existing
        const newImage = image !== "" ? image : (e.image ?? "")
        const ok = CardStore.updateCard(e.id,
                                        cardFront,
                                        backField.text.trim() !== "" ? backField.text : (e.back ?? ""),
                                        exampleField.text.trim() !== "" ? exampleField.text : (e.example ?? ""),
                                        newImage)
        if (ok)
            finishSave()
    }

    function finishSave() {
        saved = true
        if (isNew && addAnother.checked) {
            savedHint.show(cardFront.trim())
            Qt.inputMethod.reset() // a word the keyboard is still composing would stay (and keep its lookup)
            frontField.clear(); backField.clear(); exampleField.clear()
            page.backAuto = true
            page.wordSuggestions = []
            page.exampleAuto = true
            image = ""
            saved = false
            suggestTimer.stop()
            wordInfo.refreshNow() // forms and example sentences of the saved word go away with the empty box
            frontField.forceActiveFocus()
            Qt.inputMethod.reset() // the keyboard starts the new word from an empty field
        } else {
            page.StackView.view.pop()
        }
    }

    // Tap anywhere outside the text fields: drop the focus and close the keyboard.
    function dismissKeyboard(scenePoint) {
        for (const f of [frontField, backField, exampleField, keysFront, keysBack, keysExample]) {
            const q = f.mapFromItem(null, scenePoint.x, scenePoint.y)
            if (q.x >= 0 && q.y >= 0 && q.x <= f.width && q.y <= f.height)
                return
        }
        page.forceActiveFocus()
        Qt.inputMethod.hide()
    }
    // Passive handler on the page (empty area below the content) ...
    TapHandler {
        onTapped: (eventPoint) => page.dismissKeyboard(eventPoint.scenePosition)
    }

    ScrollView {
        id: scroller
        anchors.fill: parent
        contentWidth: availableWidth

        // Swiping up or down also closes the keyboard (its contentItem is the Flickable).
        Connections {
            target: scroller.contentItem
            function onMovementStarted() {
                page.forceActiveFocus()
                Qt.inputMethod.hide()
            }
        }

        ColumnLayout {
            width: parent.width
            spacing: 12

            // ... and inside the scrolled content: the Flickable swallows touches before the
            // page-level handler sees them, a handler inside the content sees them first.
            TapHandler {
                onTapped: (eventPoint) => page.dismissKeyboard(eventPoint.scenePosition)
            }

            Item { Layout.preferredHeight: 8 }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 8
                TextField {
                    id: frontField
                    Layout.fillWidth: true
                    placeholderText: CardStore.learningLanguage === "en" ? qsTr("English word or sentence")
                                     : CardStore.learningLanguage === "sv" ? qsTr("Swedish word or sentence")
                                     : qsTr("German word or sentence")
                    onAccepted: backField.forceActiveFocus()
                    onTextChanged: {
                        if (page.isNew || !activeFocus || !AppMode.full)
                            return
                        if (!page.frontEdited) { // first change of the saved word: its meaning and example no longer fit
                            page.frontEdited = true
                            if (backField.text === (page.original.back ?? ""))
                                page.backAuto = true
                            if (exampleField.text === (page.original.example ?? ""))
                                page.exampleAuto = true
                            suggestTimer.restart() // look up the new word's meaning (also if this was the only change)
                        }
                    }
                }
                GenderMark { word: page.cardFront }
                SpeakButton { speakText: frontField.text }
                StarButton {
                    visible: !page.isNew // a new card can be starred once it is saved
                    cardId: page.isNew ? -1 : page.cardId
                }
            }
            GermanKeys {
                id: keysFront
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                target: frontField
            }
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                visible: page.live && page.cardFront.trim() !== frontField.text.trim()
                opacity: 0.7
                text: qsTr("Saved as: %1").arg(page.cardFront.trim())
            }
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                visible: page.duplicateId >= 0
                color: Material.color(Material.Orange)
                text: page.isNew ? qsTr("This card already exists. Saving lets you update it.")
                                 : qsTr("Another card already has this word.")
            }

            // Suggestions while typing, like a search box: word pack (with meaning) and Wiktionary.
            // Tap one to fill in word, meaning and example.
            WordSuggestions {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                enabled: page.suggesting
                text: page.suggesting ? frontField.text : ""
                language: CardStore.learningLanguage
                onPicked: (entry) => page.pickWord(entry)
            }

            // Singular masculine / feminine, plural and example sentences (check boxes): the same block as
            // in the Dictionary, whether the word was typed here or picked in Lens
            WordDetails {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 8
                visible: page.live
                info: wordInfo
            }

            // Persian, English or anything else. Qt resolves bidi direction per paragraph.
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 8
                TextArea {
                    id: backField
                    Layout.fillWidth: true
                    Layout.minimumHeight: 80
                    wrapMode: TextEdit.Wrap
                    placeholderText: qsTr("Meaning / notes")
                    // Set the alignment explicitly from the text direction: Material places the floating
                    // label by `horizontalAlignment` but cuts the border gap by the effective (text-direction)
                    // alignment, so with Persian text the label was drawn through the border line.
                    horizontalAlignment: /^[^A-Za-z\u00C0-\u024F\u0600-\u06FF\uFB50-\uFEFF]*[\u0600-\u06FF\uFB50-\uFEFF]/.test(text)
                                         ? TextEdit.AlignRight : TextEdit.AlignLeft
                    onTextChanged: {
                        if (!page.settingBack) page.backAuto = text.trim() === ""
                        backAlign.apply() // Persian lines to the right, English / German lines to the left
                    }
                    ParagraphAlign { id: backAlign; document: backField.textDocument }
                }
                // English / German meaning can be listened to (first line); no Persian voice
                SpeakButton {
                    Layout.alignment: Qt.AlignTop
                    visible: Translator.meaningLanguage !== "fa" && !/[\u0600-\u06FF]/.test(backField.text)
                    speakText: backField.text.split("\n")[0]
                    languageTag: Translator.meaningLanguage === "en" ? "en-US" : "de-DE"
                    iconSize: 19
                    tint: "#e53935" // translation: red
                }
            }
            GermanKeys {
                id: keysBack
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                target: backField
                forLanguage: Translator.meaningLanguage === "de"
                letterSet: "de"
            }
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 20
                Layout.topMargin: -8
                visible: page.live && (page.meaningRequest >= 0 || (page.backAuto && backField.text !== ""))
                font.pixelSize: 12
                opacity: 0.6
                text: page.meaningRequest >= 0 ? qsTr("Looking up the meaning\u2026")
                                               : qsTr("Meaning filled in automatically \u2013 edit it if you like")
            }

            // Grammar lines of the back ("Pl. Hunde", "Fem. die Lehrerin", ...) with 🔊
            FormLines {
                Layout.fillWidth: true
                Layout.leftMargin: 20
                Layout.rightMargin: 8
                text: page.live ? "" : backField.text // new or changed word: the forms are in the block under the word
                word: page.cardFront
                pixelSize: 15
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 8
                TextArea {
                    id: exampleField
                    Layout.fillWidth: true
                    Layout.minimumHeight: 60
                    wrapMode: TextEdit.Wrap
                    placeholderText: qsTr("Example sentences (one per line)")
                    onTextChanged: if (!page.settingExample) page.exampleAuto = text.trim() === ""
                }
                SpeakButton { speakText: exampleField.text }
            }
            GermanKeys {
                id: keysExample
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                target: exampleField
            }
            // ---- Picture ----
            Image {
                id: preview
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Math.min(page.width - 32, 320)
                Layout.preferredHeight: visible ? Math.min(implicitHeight * width / Math.max(1, implicitWidth), 240) : 0
                visible: page.image !== ""
                source: CardStore.imageUrl(page.image)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: false
            }
            Flow {
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                spacing: 8
                visible: AppMode.full && page.image !== "" // only to remove an existing picture
                Button {
                    flat: true
                    visible: page.image !== ""
                    text: qsTr("Remove picture")
                    Material.foreground: Material.color(Material.Red)
                    onClicked: page.setImage("")
                }
            }
            Label {
                textFormat: Text.PlainText
                id: imageError
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                visible: text.length > 0
                wrapMode: Text.WordWrap
                color: Material.color(Material.Red)
            }

            // Which box a new card goes into
            RowLayout {
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Label { textFormat: Text.PlainText; text: qsTr("Box") }
                ComboBox {
                    id: boxChoice
                    Layout.preferredWidth: 160
                    model: BoxNames.all
                    currentIndex: Math.max(0, Math.min(5, page.initialBox - 1))
                }
            }

            CheckBox {
                id: addAnother
                Layout.leftMargin: 8
                visible: page.isNew
                checked: true
                text: qsTr("Add another after saving")
            }

            Button {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                highlighted: true
                enabled: frontField.text.trim().length > 0 && (page.isNew || page.duplicateId < 0)
                text: page.isNew && page.duplicateId >= 0 ? qsTr("Save…") : qsTr("Save")
                onClicked: page.save()
            }

            // Edit-only actions
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                visible: !page.isNew
                Label {
                    textFormat: Text.PlainText
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap // wraps instead of running under the buttons
                    opacity: 0.7
                    text: page.original.box > 5 ? BoxNames.name(6)
                                                : qsTr("%1 · reviewed %2×").arg(BoxNames.name(page.original.box)).arg(page.original.reviews)
                }
                Button {
                    flat: true
                    text: qsTr("Reset to %1").arg(BoxNames.name(1))
                    onClicked: { CardStore.resetCard(page.cardId); page.original = CardStore.card(page.cardId) }
                }
                Button {
                    flat: true
                    text: qsTr("Delete")
                    Material.foreground: Material.color(Material.Red)
                    onClicked: confirmDelete.open()
                }
            }
            // Take the word to another learning box, or put a copy of it there (like the Box choice above)
            RowLayout {
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                visible: !page.isNew && page.otherBoxes.length > 0
                Label { textFormat: Text.PlainText; text: qsTr("Learning box") }
                ComboBox {
                    id: targetBox
                    objectName: "targetBox"
                    Layout.fillWidth: true
                    model: page.otherBoxes
                    textRole: "label"
                    onActivated: page.transferError = ""
                }
            }
            RowLayout {
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                visible: !page.isNew && page.otherBoxes.length > 0
                spacing: 8
                Button {
                    Layout.fillWidth: true
                    objectName: "moveButton"
                    text: qsTr("Move to")
                    enabled: frontField.text.trim().length > 0 && page.duplicateId < 0
                    onClicked: page.transfer(false)
                }
                Button {
                    Layout.fillWidth: true
                    objectName: "copyButton"
                    text: qsTr("Copy to")
                    enabled: frontField.text.trim().length > 0 && page.duplicateId < 0
                    onClicked: page.transfer(true)
                }
            }
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                visible: page.transferError !== ""
                wrapMode: Text.WordWrap
                color: Material.color(Material.Orange)
                text: page.transferError
            }
            Label {
                textFormat: Text.PlainText
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.fillWidth: true
                visible: !page.isNew && page.otherBoxes.length > 0
                wrapMode: Text.WordWrap
                opacity: 0.6
                font.pixelSize: 12
                text: qsTr("Move keeps the box, progress and star. Copy adds a new card in %1 and keeps this one.").arg(BoxNames.name(1))
            }
            Item { Layout.preferredHeight: 16 }
        }
    }

    // Android: opens the system photo/file picker (no extra permission needed).
    Component { id: cameraShotPage; CameraShotPage {} }

    FileDialog {
        id: imageDialog
        title: qsTr("Choose a picture")
        fileMode: FileDialog.OpenFile
        nameFilters: [qsTr("Images (*.jpg *.jpeg *.png *.webp *.gif *.bmp)")]
        onAccepted: {
            const name = CardStore.importImage(selectedFile)
            if (name === "") {
                imageError.text = qsTr("This picture could not be loaded. Please choose a JPG or PNG image.")
            } else {
                imageError.text = ""
                page.setImage(name)
            }
        }
    }

    Dialog {
        id: duplicateDialog
        property var existing: ({})
        anchors.centerIn: parent
        width: Math.min(page.width - 32, 400)
        modal: true
        title: qsTr("Already in your box")

        ColumnLayout {
            anchors.fill: parent
            spacing: 8
            Label {
                textFormat: Text.PlainText
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                font.bold: true
                text: duplicateDialog.existing.front ?? ""
            }
            MeaningText {
                Layout.fillWidth: true
                text: duplicateDialog.existing.back ?? ""
                visible: text !== ""
            }
            Label {
                textFormat: Text.PlainText
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.7
                text: (duplicateDialog.existing.box ?? 1) > 5
                      ? BoxNames.name(6)
                      : qsTr("%1 · reviewed %2×").arg(BoxNames.name(duplicateDialog.existing.box ?? 1)).arg(duplicateDialog.existing.reviews ?? 0)
            }
            Label {
                textFormat: Text.PlainText
                Layout.fillWidth: true
                Layout.topMargin: 4
                wrapMode: Text.WordWrap
                text: qsTr("Update it with what you typed here? Its box and progress are kept.")
            }
            Button {
                Layout.fillWidth: true
                highlighted: true
                text: qsTr("Update existing card")
                onClicked: { duplicateDialog.close(); page.updateExisting() }
            }
            Button {
                Layout.fillWidth: true
                text: qsTr("Open existing card")
                onClicked: {
                    duplicateDialog.close()
                    page.StackView.view.replace(page, Qt.resolvedUrl("CardEditPage.qml"),
                                                { cardId: duplicateDialog.existing.id })
                }
            }
            Button {
                Layout.fillWidth: true
                flat: true
                text: qsTr("Cancel")
                onClicked: duplicateDialog.close()
            }
        }
    }

    Dialog {
        id: confirmDelete
        anchors.centerIn: parent
        modal: true
        title: qsTr("Delete this card?")
        standardButtons: Dialog.Yes | Dialog.No
        onAccepted: {
            page.saved = true // removeCard deletes the stored picture itself
            CardStore.removeCard(page.cardId)
            page.StackView.view.pop()
        }
    }

    ToolTip {
        id: savedHint
        function show(word) { showText(qsTr("Saved: %1").arg(word)) }
        function showText(t) { text = t; open() }
        timeout: 1500
        x: (parent.width - width) / 2
        y: parent.height - height - 24
    }
}
