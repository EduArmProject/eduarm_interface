#!/bin/bash
# Lance l'écran en plein écran sur la Pi, SANS ROS (simulation), sans bureau (eglfs).
# Usage : ./scripts/lancer.sh          ou   ./scripts/lancer.sh linuxfb
cd "$(dirname "$0")/.."
export QT_QPA_PLATFORM="${1:-eglfs}"
export QT_QUICK_CONTROLS_STYLE=Basic
export QT_QPA_EGLFS_HIDECURSOR=1
exec python3 main.py --plein-ecran
