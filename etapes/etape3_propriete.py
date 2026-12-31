"""ÉTAPE 3 : une propriété Python que le QML affiche en direct.

- pyqtProperty : une valeur lisible depuis le QML (backend.angle)
- pyqtSignal   : prévient le QML que la valeur a changé
- QTimer       : appelle une fonction régulièrement (ici, simule un moteur)
"""
import os
import sys

from PyQt6.QtCore import QObject, QTimer, pyqtProperty, pyqtSignal, pyqtSlot
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQml import QQmlApplicationEngine

ICI = os.path.dirname(os.path.abspath(__file__))


class Backend(QObject):
    angleChanged = pyqtSignal()            # le "notify" de la propriété

    def __init__(self):
        super().__init__()
        self._angle = 0.0
        self._consigne = 0.0
        self.timer = QTimer()
        self.timer.timeout.connect(self.avancer)
        self.timer.start(50)               # toutes les 50 ms = 20 fois par seconde

    @pyqtProperty(float, notify=angleChanged)
    def angle(self):
        return self._angle

    @pyqtSlot(float)
    def envoyerConsigne(self, valeur):
        print(f"Nouvelle consigne : {valeur:.0f}°")
        self._consigne = valeur

    def avancer(self):
        """Simule un moteur qui va vers la consigne à 30 °/s."""
        pas = 30 * 0.05
        ecart = self._consigne - self._angle
        if abs(ecart) < 0.01:
            return
        self._angle += max(-pas, min(pas, ecart))
        self.angleChanged.emit()           # sans cette ligne, l'écran ne bouge pas


app = QGuiApplication(sys.argv)
backend = Backend()
engine = QQmlApplicationEngine()
engine.rootContext().setContextProperty("backend", backend)
engine.load(os.path.join(ICI, "etape3_propriete.qml"))
if not engine.rootObjects():
    sys.exit(1)
sys.exit(app.exec())
