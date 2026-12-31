"""ÉTAPE 2 : relier QML et Python.

Un objet Python (QObject) est donné au QML sous le nom "backend".
Les fonctions marquées @pyqtSlot peuvent être appelées depuis le QML.
"""
import os
import sys

from PyQt6.QtCore import QObject, pyqtSlot
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQml import QQmlApplicationEngine

ICI = os.path.dirname(os.path.abspath(__file__))


class Backend(QObject):
    def __init__(self):
        super().__init__()
        self.compteur = 0

    @pyqtSlot(result=str)              # appelable depuis QML, renvoie un texte
    def activer(self):
        self.compteur += 1
        print(f"Bouton appuyé {self.compteur} fois")   # s'affiche dans le terminal
        return f"Moteurs activés ({self.compteur})"


app = QGuiApplication(sys.argv)
backend = Backend()
engine = QQmlApplicationEngine()
engine.rootContext().setContextProperty("backend", backend)   # nom visible dans le QML
engine.load(os.path.join(ICI, "etape2_bouton.qml"))
if not engine.rootObjects():
    sys.exit(1)
sys.exit(app.exec())
