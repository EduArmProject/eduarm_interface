// ÉTAPE 2 : un bouton QML qui appelle une fonction Python.
import QtQuick
import QtQuick.Controls

Window {
    width: 1024; height: 600; visible: true
    color: "#111111"

    Column {
        anchors.centerIn: parent
        spacing: 30

        Text {
            id: message                     // un id permet de désigner cet élément
            text: "Appuie sur le bouton"
            color: "white"
            font.pixelSize: 32
        }

        Button {
            text: "Activer"
            font.pixelSize: 28
            width: 300; height: 90
            // "backend" est l'objet Python donné au QML dans etape2_bouton.py
            onClicked: message.text = backend.activer()
        }
    }
}
