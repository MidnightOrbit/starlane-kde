// Starlane widget palette — follows the active KDE colour scheme, so switching
// Starlane variants (Solar, Crimson, …) recolours the widgets live.
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    visible: false
    readonly property color text: Kirigami.Theme.textColor
    readonly property color bg: Kirigami.Theme.backgroundColor
    readonly property color dim: Kirigami.Theme.disabledTextColor
    readonly property color faint: Qt.alpha(Kirigami.Theme.disabledTextColor, 0.45)
    readonly property color teal: Kirigami.Theme.focusColor            // primary accent
    readonly property color tealDeep: Qt.darker(Kirigami.Theme.focusColor, 1.6)
    readonly property color amber: Kirigami.Theme.neutralTextColor     // secondary accent
    readonly property color red: Kirigami.Theme.negativeTextColor
    readonly property color green: Kirigami.Theme.positiveTextColor
    readonly property string labelFont: "Rajdhani"
    readonly property string numberFont: "Exo 2"

    // cool -> warm -> hot
    function tempColor(t, warm, hot) {
        if (isNaN(t)) return dim
        if (t <= warm) return teal
        if (t >= hot) return red
        const mid = (warm + hot) / 2
        if (t < mid) return Qt.tint(teal, Qt.rgba(amber.r, amber.g, amber.b, (t - warm) / (mid - warm)))
        return Qt.tint(amber, Qt.rgba(red.r, red.g, red.b, (t - mid) / (hot - mid)))
    }
    function loadColor(p) {
        if (p < 70) return teal
        if (p < 90) return amber
        return red
    }
}
