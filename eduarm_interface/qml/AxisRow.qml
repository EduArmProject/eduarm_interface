import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// One axis: name and state, real angle, -5 / slider / +5, target angle.
// On the slider bar:
//   - grey bar     : the whole range of the axis (min ... max)
//   - yellow area  : from 0° to the REAL position of the arm
//   - white mark   : REAL position of the arm
//   - yellow circle: TARGET chosen by the user (drag it)
Item {
    id: row
    property var limit                 // {label, min, max}
    property var axis                  // {position, target, enabled, homed, inPosition, alive, fault}
    property real target               // target chosen on the screen (degrees)
    property bool active               // the arm accepts commands
    property bool modified             // target differs from what the arm is doing
    signal targetEdited(real value)
    signal released()
    signal editRequested()             // tap on the target value: open the keypad

    readonly property real lo: limit ? limit.min : -180
    readonly property real hi: limit ? limit.max : 180
    readonly property real position: axis ? axis.position : 0
    readonly property string state_: !axis || !axis.alive ? "hors ligne"
                                    : axis.fault ? "défaut"
                                    : !axis.enabled ? "moteur coupé"
                                    : axis.inPosition ? "en position" : "en mouvement"
    readonly property color stateColor: state_ === "hors ligne" || state_ === "défaut" ? Theme.red
                                      : state_ === "moteur coupé" ? Theme.muted
                                      : state_ === "en position" ? Theme.green : Theme.yellow

    function frac(v) { return Math.max(0, Math.min(1, (v - lo) / (hi - lo))) }

    implicitHeight: 76

    Rectangle {                         // the row lights up when its target was changed
        anchors.fill: parent
        radius: 10
        color: row.modified ? Qt.rgba(0.96, 0.66, 0, 0.10) : "transparent"
        border.color: row.modified ? Qt.rgba(0.96, 0.66, 0, 0.45) : "transparent"
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 10

        ColumnLayout {                   // name + state
            Layout.preferredWidth: 104
            spacing: 2
            RowLayout {
                spacing: 7
                Rectangle { width: 11; height: 11; radius: 6; color: row.stateColor }
                Text { text: row.limit ? row.limit.label : ""; color: Theme.text; font.pixelSize: 17; font.bold: true }
            }
            Text { text: row.state_; color: Theme.muted; font.pixelSize: 12; leftPadding: 18 }
        }

        ColumnLayout {                   // real angle
            Layout.preferredWidth: 78
            spacing: 0
            Text {
                Layout.alignment: Qt.AlignRight
                text: row.position.toFixed(1) + "°"
                color: Theme.text
                font.pixelSize: 22
            }
            Text { Layout.alignment: Qt.AlignRight; text: "réel"; color: Theme.muted; font.pixelSize: 11 }
        }

        StepButton { label: "−5"; enabled: row.active; onClicked: { row.targetEdited(row.target - 5); row.released() } }

        Slider {
            id: slider
            Layout.fillWidth: true
            Layout.fillHeight: true
            from: row.lo
            to: row.hi
            stepSize: 1
            snapMode: Slider.SnapAlways
            value: row.target
            enabled: row.active
            leftPadding: 18
            rightPadding: 18
            topPadding: 6
            bottomPadding: 22
            onMoved: row.targetEdited(value)
            onPressedChanged: if (!pressed) row.released()

            background: Item {
                x: slider.leftPadding
                y: slider.topPadding
                width: slider.availableWidth
                height: slider.availableHeight
                readonly property real cy: height / 2
                readonly property real zx: row.frac(0) * width
                readonly property real px: row.frac(row.position) * width

                Rectangle {                       // whole range
                    y: parent.cy - 7; width: parent.width; height: 14; radius: 7
                    color: Theme.track
                    border.color: "#5A5A5A"
                }
                Rectangle {                       // from 0 to the real position
                    x: Math.min(parent.zx, parent.px)
                    y: parent.cy - 7
                    width: Math.abs(parent.px - parent.zx)
                    height: 14
                    radius: 7
                    color: Theme.yellow
                    opacity: row.active ? 0.45 : 0.2
                }
                Repeater {                        // ticks every 45 degrees
                    model: Math.floor((row.hi - row.lo) / 45) + 1
                    Rectangle {
                        readonly property real v: Math.ceil(row.lo / 45) * 45 + index * 45
                        visible: v <= row.hi
                        x: row.frac(v) * parent.width - 1
                        y: parent.cy + 9
                        width: 2; height: v === 0 ? 9 : 6
                        color: v === 0 ? Theme.text : "#6A6A6A"
                    }
                }
                Text { x: 0; y: parent.cy + 17; text: row.lo + "°"; color: Theme.muted; font.pixelSize: 11 }
                Text {
                    x: parent.zx - width / 2; y: parent.cy + 17
                    visible: row.lo < 0 && row.hi > 0
                    text: "0°"; color: Theme.muted; font.pixelSize: 11
                }
                Text {
                    x: parent.width - width; y: parent.cy + 17
                    text: row.hi + "°"; color: Theme.muted; font.pixelSize: 11
                }
                Rectangle {                       // real position mark
                    x: parent.px - 2; y: parent.cy - 15
                    width: 4; height: 30; radius: 2
                    color: Theme.text
                    visible: row.axis !== null && row.axis !== undefined && row.axis.alive
                }
            }

            handle: Rectangle {
                x: slider.leftPadding + slider.visualPosition * slider.availableWidth - width / 2
                y: slider.topPadding + slider.availableHeight / 2 - height / 2
                width: 36; height: 36; radius: 18
                color: row.active ? Theme.yellow : "#6A6A6A"
                border.color: Theme.bg
                border.width: 3

                Rectangle {                       // value bubble while dragging
                    visible: slider.pressed
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.top
                    anchors.bottomMargin: 4
                    width: bubble.implicitWidth + 16; height: 26; radius: 6
                    color: Theme.yellow
                    Text {
                        id: bubble
                        anchors.centerIn: parent
                        text: slider.value.toFixed(0) + "°"
                        color: Theme.bg; font.pixelSize: 15; font.bold: true
                    }
                }
            }
        }

        StepButton { label: "+5"; enabled: row.active; onClicked: { row.targetEdited(row.target + 5); row.released() } }

        Rectangle {                      // target angle: tap to type a value
            Layout.preferredWidth: 78
            Layout.preferredHeight: 54
            radius: 8
            color: editArea.pressed ? Theme.border : (row.active ? Theme.raised : "transparent")
            border.color: row.modified ? Theme.yellow : (row.active ? "#555555" : "transparent")
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 0
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: row.target.toFixed(0) + "°"
                    color: row.modified ? Theme.yellow : (row.active ? Theme.text : Theme.muted)
                    font.pixelSize: 20
                    font.bold: row.modified
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: row.active ? "toucher" : "consigne"
                    color: Theme.muted; font.pixelSize: 11
                }
            }
            MouseArea {
                id: editArea
                anchors.fill: parent
                enabled: row.active
                onClicked: row.editRequested()
            }
        }
    }

    component StepButton: Button {
        id: sb
        property string label
        implicitWidth: 50
        implicitHeight: 48
        contentItem: Text {
            text: sb.label; color: sb.enabled ? Theme.text : "#5A5A5A"; font.pixelSize: 17
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 8
            color: sb.down ? Theme.border : Theme.raised
            opacity: sb.enabled ? 1 : 0.35
        }
    }
}
