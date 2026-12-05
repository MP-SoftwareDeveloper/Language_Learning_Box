pragma Singleton
import QtCore
import QtQuick

// Colour theme, stored in QSettings ("ui/theme"); switched in Settings.
// "light" = the normal look, "dark" = dark look.
QtObject {
    property alias mode: store.theme
    readonly property bool dark: store.theme === "dark"

    property Settings store: Settings {
        id: store
        category: "ui"
        property string theme: "light"
    }
}
