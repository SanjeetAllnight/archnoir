import QtQuick

Rectangle {
    id: panel

    property bool frosted: false
    property color panelColor: "#D9111514"
    property color panelBorder: "#4DC9C4B7"

    radius: 15
    color: panelColor
    border.width: 1
    border.color: frosted ? Qt.tint(panelBorder, "#1CFFFFFF") : panelBorder
    gradient: frosted ? frost : null
    Gradient {
        id: frost
        GradientStop { position: 0; color: Qt.tint(panel.panelColor, "#19FFFFFF") }
        GradientStop { position: 0.42; color: Qt.tint(panel.panelColor, "#07FFFFFF") }
        GradientStop { position: 1; color: Qt.tint(panel.panelColor, "#19000000") }
    }
    antialiasing: true
}
