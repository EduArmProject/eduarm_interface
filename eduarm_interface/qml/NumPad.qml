import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// On-screen numeric keypad to type a target angle.
// Open it with openFor(axisIndex, label, min, max, currentValue).
Popup {
    id: pad
    property int axisIndex: -1
    property string label: ""
    property real minValue: -180
    property real maxValue: 180
    property string entry: ""          // text typed by the user
    property bool fresh: true          // the next digit replaces the current value
    property string error: ""
    signal accepted(int axisIndex, real value)

    function openFor(i, lbl, lo, hi, current) {
        axisIndex = i; label = lbl; minValue = lo; maxValue = hi
        entry = Math.round(current).toString(); fresh = true; error = ""
        open()
    }
    function press(k) {
        error = ""
        if (k === "←") { entry = fresh ? "" : entry.slice(0, -1); fresh = false; return }
        if (k === "C") { entry = ""; fresh = false; return }
        if (k === "±") {
            entry = entry.startsWith("-") ? entry.slice(1) : "-" + entry; fresh = false; return
        }
        if (fresh) { entry = ""; fresh = false }
        if (k === "," && entry.indexOf(",") >= 0) return
        if (entry.replace("-", "").replace(",", "").length >= 5) return
        entry += k
    }
    function validate() {
        var v = parseFloat(entry.replace(",", "."))
        if (entry === "" || entry === "-" || isNaN(v)) { error = "Entrez une valeur"; return }
        if (v < minValue || v > maxValue) { error = "Entre " + minValue + "° et " + maxValue + "°"; return }
        accepted(axisIndex, v)
        close()
    }

    // Not modal: STOP (bottom right) stays usable while the keypad is open.
    parent: Overlay.overlay
    x: 190
    y: (parent.height - height) / 2 + 20
    width: 360
    height: 500
    modal: false
    closePolicy: Popup.CloseOnEscape
    padding: 16
    background: Rectangle { radius: 16; color: Theme.panel; border.color: Theme.border }

    contentItem: ColumnLayout {
        spacing: 10

        Text { text: pad.label + " : consigne"; color: Theme.text; font.pixelSize: 19; font.bold: true }
        Text { text: "Entre " + pad.minValue + "° et " + pad.maxValue + "°"; color: Theme.muted; font.pixelSize: 13 }

        Rectangle {                                   // display
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            radius: 10
            color: Theme.bg
            border.color: pad.error !== "" ? Theme.red : Theme.yellow
            border.width: 2
            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: 16
                text: (pad.entry === "" ? "0" : pad.entry) + " °"
                color: pad.fresh ? Theme.muted : Theme.text
                font.pixelSize: 32
                font.bold: true
            }
        }
        Text {
            Layout.preferredHeight: 16
            text: pad.error
            color: Theme.red
            font.pixelSize: 14
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 4
            rowSpacing: 8
            columnSpacing: 8
            Repeater {
                model: ["7", "8", "9", "←", "4", "5", "6", "C", "1", "2", "3", "±", "0", ","]
                delegate: Button {
                    id: key
                    required property string modelData
                    required property int index
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.columnSpan: modelData === "0" ? 2 : 1
                    onClicked: pad.press(modelData)
                    contentItem: Text {
                        text: key.modelData
                        color: Theme.text
                        font.pixelSize: 24
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        radius: 10
                        color: key.down ? Theme.border
                              : ("←C±".indexOf(key.modelData) >= 0 ? "#333333" : Theme.raised)
                    }
                }
            }
            ActionButton {                            // last row: cancel / OK
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: "Annuler"
                onClicked: pad.close()
            }
        }
        ActionButton {
            Layout.fillWidth: true
            Layout.preferredHeight: 58
            text: "Valider"
            tone: Theme.yellow
            dark: true
            font.bold: true
            onClicked: pad.validate()
        }
    }
}
