// ÉTAPE 1 : une fenêtre décrite en QML.
// QML décrit CE QUI EST AFFICHÉ : des éléments imbriqués, avec des propriétés.
import QtQuick

Window {
    width: 1024                 // taille de l'écran du bras
    height: 600
    visible: true
    color: "#111111"            // fond noir EduArm

    Text {
        anchors.centerIn: parent    // centré dans la fenêtre
        text: "Bonjour EduArm"
        color: "#F5A800"            // jaune EduArm
        font.pixelSize: 48
        font.bold: true
    }
}
