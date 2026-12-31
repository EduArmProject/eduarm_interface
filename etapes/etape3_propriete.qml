// ÉTAPE 3 : un affichage qui se met à jour tout seul (propriété Python liée).
import QtQuick
import QtQuick.Controls

Window {
    width: 1024; height: 600; visible: true
    color: "#111111"

    Column {
        anchors.centerIn: parent
        spacing: 30

        // Liaison : ce texte se recalcule chaque fois que backend.angle change.
        Text {
            text: "Position : " + backend.angle.toFixed(1) + "°"
            color: "white"
            font.pixelSize: 40
        }
        Text {
            text: "Consigne : " + slider.value.toFixed(0) + "°"
            color: "#F5A800"
            font.pixelSize: 28
        }
        Slider {
            id: slider
            width: 700
            from: -90; to: 90; value: 0
            stepSize: 1
            snapMode: Slider.SnapAlways
            // Au relâchement du doigt, on envoie la consigne au Python
            onPressedChanged: if (!pressed) backend.envoyerConsigne(value)
        }
    }
}
