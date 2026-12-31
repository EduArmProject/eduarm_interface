import QtQuick
import QtQuick.Controls

// Big touch button. tone = background colour, dark = dark text,
// highlight = yellow outline to show "this is the next step".
Button {
    id: btn
    property color tone: Theme.raised
    property bool dark: false
    property bool highlight: false
    implicitHeight: 52
    font.pixelSize: 17
    contentItem: Text {
        text: btn.text
        font: btn.font
        color: btn.dark ? Theme.bg : Theme.text
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    background: Rectangle {
        radius: 10
        color: btn.down ? Qt.darker(btn.tone, 1.3) : btn.tone
        border.color: btn.highlight && btn.enabled ? Theme.yellow : Theme.border
        border.width: btn.highlight && btn.enabled ? 3 : 1
        opacity: btn.enabled ? 1.0 : 0.35
    }
}
