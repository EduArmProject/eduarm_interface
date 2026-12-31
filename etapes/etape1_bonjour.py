"""ÉTAPE 1 : le minimum pour afficher un fichier QML avec Python.

Lancer :  python3 etape1_bonjour.py
"""
import os
import sys

from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQml import QQmlApplicationEngine

ICI = os.path.dirname(os.path.abspath(__file__))

app = QGuiApplication(sys.argv)          # 1. l'application Qt (gère l'écran, le tactile)
engine = QQmlApplicationEngine()         # 2. le moteur qui lit et affiche le QML
engine.load(os.path.join(ICI, "etape1_bonjour.qml"))
if not engine.rootObjects():             # le QML contient une erreur : on s'arrête
    sys.exit(1)
sys.exit(app.exec())                     # 3. boucle infinie : attend les événements
