import QtQuick

// Small rounded status label (top bar)
Rectangle {
    property string label
    property color tone: Theme.muted
    implicitWidth: txt.implicitWidth + 28
    implicitHeight: 32
    radius: 16
    color: Qt.rgba(tone.r, tone.g, tone.b, 0.16)
    border.color: tone
    border.width: 1
    Text {
        id: txt
        anchors.centerIn: parent
        text: parent.label
        color: parent.tone
        font.pixelSize: 15
    }
}
