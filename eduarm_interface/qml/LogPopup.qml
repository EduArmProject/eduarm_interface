import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Journal: all the messages, most recent first, with a filter on warnings / errors.
Popup {
    id: logPopup
    property bool alertsOnly: false
    readonly property var entries: alertsOnly
        ? backend.log.filter(function(e) { return e.level !== "info" })
        : backend.log

    function levelColor(level) {
        return level === "error" ? Theme.red : level === "warning" ? Theme.yellow : Theme.muted
    }

    // Not modal and above the STOP button: STOP stays usable while the journal is open.
    parent: Overlay.overlay
    x: parent.width - width - 10
    y: 66
    width: 600
    height: 412
    modal: false
    closePolicy: Popup.CloseOnPressOutside | Popup.CloseOnEscape
    padding: 14
    background: Rectangle { radius: 14; color: Theme.panel; border.color: Theme.border }

    contentItem: ColumnLayout {
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Text {
                text: "Journal"
                color: Theme.text; font.pixelSize: 19; font.bold: true
            }
            Text {
                Layout.fillWidth: true
                text: logPopup.entries.length + " message" + (logPopup.entries.length > 1 ? "s" : "")
                color: Theme.muted; font.pixelSize: 13
            }
            ActionButton {
                implicitHeight: 40; implicitWidth: 92; font.pixelSize: 14
                text: "Tout"
                tone: logPopup.alertsOnly ? Theme.raised : Theme.yellow
                dark: !logPopup.alertsOnly
                onClicked: logPopup.alertsOnly = false
            }
            ActionButton {
                implicitHeight: 40; implicitWidth: 120; font.pixelSize: 14
                text: "Alertes"
                tone: logPopup.alertsOnly ? Theme.yellow : Theme.raised
                dark: logPopup.alertsOnly
                onClicked: logPopup.alertsOnly = true
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 10
            color: Theme.bg
            clip: true

            ListView {
                id: list
                anchors.fill: parent
                anchors.margins: 6
                model: logPopup.entries
                spacing: 2
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 14 }
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: list.width - 16
                    height: Math.max(36, msg.implicitHeight + 14)
                    radius: 6
                    color: index % 2 === 0 ? "#181818" : "transparent"
                    Rectangle {
                        x: 8; anchors.verticalCenter: parent.verticalCenter
                        width: 10; height: 10; radius: 5
                        color: logPopup.levelColor(modelData.level)
                    }
                    Text {
                        x: 26; anchors.verticalCenter: parent.verticalCenter
                        text: modelData.time
                        color: Theme.muted; font.pixelSize: 13; font.family: "monospace"
                    }
                    Text {
                        id: msg
                        x: 104; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 112
                        text: modelData.text
                        wrapMode: Text.Wrap
                        color: modelData.level === "info" ? Theme.text : logPopup.levelColor(modelData.level)
                        font.pixelSize: 15
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: list.count === 0
                    text: logPopup.alertsOnly ? "Aucune alerte" : "Aucun message"
                    color: Theme.muted; font.pixelSize: 15
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            ActionButton {
                Layout.preferredWidth: 160
                implicitHeight: 46; font.pixelSize: 15
                text: "Effacer le journal"
                enabled: backend.log.length > 0
                onClicked: backend.clearLog()
            }
            Item { Layout.fillWidth: true }
            ActionButton {
                Layout.preferredWidth: 140
                implicitHeight: 46; font.pixelSize: 15
                text: "Fermer"
                tone: Theme.yellow; dark: true
                onClicked: logPopup.close()
            }
        }
    }
}
