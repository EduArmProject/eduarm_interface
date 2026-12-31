import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// EduArm touchscreen, 1024 x 600.
// `backend` is the Python object (simulation or ROS), see eduarm_interface/backend.py
ApplicationWindow {
    id: root
    width: 1024
    height: 600
    visible: true
    visibility: startFullscreen ? Window.FullScreen : Window.Windowed
    title: "EduArm"
    color: Theme.bg

    property var targets: []                 // targets shown on the screen (degrees)
    property var edit: []                    // per axis: 0 = follows the arm, 1 = edited, 2 = sent, waiting
    property real speedPct: 50
    property bool direct: false              // move as soon as the slider is released

    readonly property bool canMove: backend.connected && backend.allEnabled && !backend.estop
                                    && backend.busy === ""

    function axisTarget(i) { return i < backend.axes.length ? backend.axes[i].target : 0 }
    function isModified(i) { return edit[i] === 1 && Math.abs(targets[i] - axisTarget(i)) > 0.5 }
    readonly property int modifiedCount: {
        var n = 0
        for (var i = 0; i < targets.length; i++) if (isModified(i)) n++
        return n
    }

    function setTarget(i, v) {               // the user moves an axis
        var lim = backend.limits[i]
        var t = targets.slice(); t[i] = Math.round(Math.max(lim.min, Math.min(lim.max, v))); targets = t
        var e = edit.slice(); e[i] = 1; edit = e
    }
    function resetTargets() {                // forget the user's changes
        var t = [], e = [], same = targets.length === backend.limits.length
        for (var i = 0; i < backend.limits.length; i++) {
            t.push(Math.round(axisTarget(i))); e.push(0)
            if (targets[i] !== t[i] || edit[i] !== 0) same = false
        }
        if (!same) { targets = t; edit = e }
    }
    function syncTargets() {                 // axes not edited by the user follow the arm
        if (!canMove || edit.length !== backend.limits.length) { resetTargets(); return }
        var t = targets.slice(), e = edit.slice(), changed = false
        for (var i = 0; i < t.length; i++) {
            var at = Math.round(axisTarget(i))
            if (e[i] === 2 && Math.abs(at - t[i]) <= 0.5) { e[i] = 0; changed = true }
            if (e[i] === 0 && t[i] !== at) { t[i] = at; changed = true }
        }
        if (changed) { targets = t; edit = e }
    }
    function send() {
        if (!canMove || modifiedCount === 0) return
        backend.sendTargets(targets, speedPct)
        var e = edit.slice()
        for (var i = 0; i < e.length; i++) if (e[i] === 1) e[i] = 2
        edit = e
    }

    Component.onCompleted: resetTargets()
    Connections {
        target: backend
        function onChanged() { root.syncTargets() }
    }

    // ---------------------------------------------------------------- top bar
    Rectangle {
        id: topBar
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: 62
        color: Theme.panel

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 10
            spacing: 12

            Image {
                source: "images/logo_eduarm_dark.png"
                Layout.preferredHeight: 50
                Layout.preferredWidth: 50 * sourceSize.width / sourceSize.height
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
            }
            Pill {
                label: !backend.connected ? "Bras déconnecté" : (backend.mock ? "Bras simulé" : "Bras connecté")
                tone: !backend.connected ? Theme.red : (backend.mock ? Theme.blue : Theme.green)
            }
            Pill {
                visible: backend.connected
                label: backend.allEnabled ? "Moteurs actifs" : "Moteurs coupés"
                tone: backend.allEnabled ? Theme.green : Theme.muted
            }
            Pill {
                visible: backend.connected
                label: backend.allHomed ? "Origine faite" : "Origine à faire"
                tone: backend.allHomed ? Theme.green : Theme.yellow
            }
            Item { Layout.fillWidth: true }
            Rectangle {                           // last message: tap to open the journal
                id: logButton
                readonly property var last: backend.log.length > 0 ? backend.log[0] : null
                readonly property color tone: !last ? Theme.border
                                             : last.level === "error" ? Theme.red
                                             : last.level === "warning" ? Theme.yellow : Theme.border
                Layout.preferredWidth: 400
                Layout.preferredHeight: 44
                radius: 10
                color: logArea.pressed ? Theme.border : Theme.raised
                border.color: tone
                border.width: last && last.level !== "info" ? 2 : 1
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 8
                    Rectangle {
                        width: 10; height: 10; radius: 5
                        color: logButton.last && logButton.last.level !== "info" ? logButton.tone : Theme.muted
                    }
                    Text {
                        text: logButton.last ? logButton.last.time : ""
                        color: Theme.muted; font.pixelSize: 13
                    }
                    Text {
                        Layout.fillWidth: true
                        text: logButton.last ? logButton.last.text : "Journal vide"
                        color: Theme.text; font.pixelSize: 15
                        elide: Text.ElideRight
                    }
                    Text { text: "▾"; color: Theme.text; font.pixelSize: 18 }
                }
                MouseArea { id: logArea; anchors.fill: parent; onClicked: logPopup.open() }
            }
        }
    }

    // ---------------------------------------------------------------- guidance banner
    Rectangle {
        id: banner
        anchors { left: parent.left; right: parent.right; top: topBar.bottom; margins: 0 }
        height: 40
        readonly property var info: (function() {
            if (!backend.connected) return [Theme.red, "Bras non connecté : vérifiez que le programme du bras est lancé"]
            if (backend.estop) return [Theme.red, "Arrêt d'urgence enclenché : relâchez-le, puis réactivez les moteurs"]
            if (backend.anyFault) return [Theme.red, "Défaut sur un axe : appuyez sur « Effacer les défauts »"]
            if (backend.busy !== "") return [Theme.blue, backend.busy + " en cours…"]
            if (!backend.allEnabled) return [Theme.yellow, "Étape 1 : appuyez sur « Activer les moteurs »"]
            if (!backend.allHomed) return [Theme.yellow, "Étape 2 : appuyez sur « Prise d'origine »"]
            if (root.modifiedCount > 0 && !root.direct)
                return [Theme.green, root.modifiedCount + (root.modifiedCount > 1 ? " axes modifiés" : " axe modifié")
                        + " : appuyez sur « Envoyer » pour bouger le bras"]
            return [Theme.green, "Prêt : déplacez le rond jaune d'un axe pour choisir son angle"]
        })()
        color: Qt.rgba(info[0].r, info[0].g, info[0].b, 0.14)
        Rectangle { width: 6; height: parent.height; color: banner.info[0] }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            x: 20
            text: banner.info[1]
            color: Theme.text
            font.pixelSize: 16
        }
    }

    // ---------------------------------------------------------------- body
    RowLayout {
        anchors { left: parent.left; right: parent.right; top: banner.bottom; bottom: parent.bottom }
        anchors.margins: 8
        spacing: 8

        Rectangle {                                   // axes
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: Theme.panel
            radius: 12

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 4
                spacing: 2
                Repeater {
                    model: backend.limits.length
                    delegate: AxisRow {
                        required property int index
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        limit: backend.limits[index]
                        axis: index < backend.axes.length ? backend.axes[index] : null
                        target: index < root.targets.length ? root.targets[index] : 0
                        active: root.canMove
                        modified: root.isModified(index)
                        onTargetEdited: function(v) { root.setTarget(index, v) }
                        onEditRequested: numpad.openFor(index, limit.label, limit.min, limit.max,
                                                        root.targets[index])
                        onReleased: if (root.direct) root.send()
                    }
                }
            }
        }

        Rectangle {                                   // commands
            Layout.preferredWidth: 262
            Layout.fillHeight: true
            color: Theme.panel
            radius: 12

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 9

                ActionButton {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    text: backend.allEnabled ? "Couper les moteurs" : "Activer les moteurs"
                    tone: backend.allEnabled ? Theme.raised : Theme.green
                    highlight: !backend.allEnabled
                    enabled: backend.connected && !backend.estop
                    onClicked: backend.setEnabled(!backend.allEnabled)
                }
                ActionButton {
                    Layout.fillWidth: true
                    text: "Prise d'origine"
                    highlight: backend.allEnabled && !backend.allHomed
                    enabled: root.canMove
                    onClicked: backend.home()
                }
                ActionButton {
                    Layout.fillWidth: true
                    visible: backend.anyFault
                    text: "Effacer les défauts"
                    tone: Theme.red
                    highlight: true
                    onClicked: backend.clearFaults()
                }

                Text { text: "Vitesse"; color: Theme.muted; font.pixelSize: 14; topPadding: 4 }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: [["Lente", 25], ["Moyenne", 50], ["Rapide", 100]]
                        delegate: ActionButton {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 44
                            font.pixelSize: 15
                            text: modelData[0]
                            tone: root.speedPct === modelData[1] ? Theme.yellow : Theme.raised
                            dark: root.speedPct === modelData[1]
                            onClicked: root.speedPct = modelData[1]
                        }
                    }
                }

                Switch {
                    id: directSwitch
                    checked: root.direct
                    onToggled: root.direct = checked
                    text: "Mouvement immédiat"
                    palette.windowText: Theme.text
                    font.pixelSize: 15
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    ActionButton {                    // forget the changes made on the screen
                        Layout.preferredWidth: 84
                        Layout.preferredHeight: 60
                        font.pixelSize: 15
                        text: "Annuler"
                        enabled: root.modifiedCount > 0
                        onClicked: root.resetTargets()
                    }
                    ActionButton {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 60
                        text: root.modifiedCount > 0 ? "Envoyer (" + root.modifiedCount + ")" : "Envoyer"
                        tone: Theme.yellow
                        dark: true
                        font.bold: true
                        enabled: root.canMove && root.modifiedCount > 0
                        onClicked: root.send()
                    }
                }

                Item { Layout.fillHeight: true }

                Button {                              // STOP, bottom right: easy to reach
                    id: stopBtn
                    Layout.fillWidth: true
                    Layout.preferredHeight: 84
                    onClicked: backend.stop()
                    contentItem: Text {
                        text: "STOP"; color: "white"; font.pixelSize: 32; font.bold: true
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        radius: 12
                        color: stopBtn.down ? Qt.darker(Theme.red, 1.3) : Theme.red
                        border.color: "#FFFFFF"
                        border.width: stopBtn.down ? 4 : 0
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- popups
    LogPopup { id: logPopup }
    NumPad {
        id: numpad
        onAccepted: function(i, v) {
            root.setTarget(i, v)
            if (root.direct) root.send()
        }
    }
}
