# eduarm_interface

Interface de l'écran tactile du bras EduArm (1024 × 600), en Python + Qt Quick (PyQt6).

Ce repo **ne dépend pas de ROS** : il contient les écrans et un bras **simulé**. Il marche seul, sur n'importe quel PC. Le lien avec ROS se trouve dans le paquet `eduarm_display` du repo `eduarm_main`.

## Organisation

```
eduarm_interface/
├── eduarm_interface/        ← le paquet Python (importable)
│   ├── backend.py           ← le CONTRAT entre l'écran et le reste du bras
│   ├── simulation.py        ← bras simulé (sans ROS)
│   ├── config.py            ← noms, butées et vitesses par défaut des 6 axes
│   ├── app.py               ← lance l'écran avec le backend qu'on lui donne
│   └── qml/                 ← les écrans
│       ├── Main.qml         ← l'écran complet
│       ├── AxisRow.qml      ← une ligne d'axe (barre d'angle)
│       ├── NumPad.qml       ← pavé numérique pour taper une consigne
│       ├── LogPopup.qml     ← journal déroulant
│       ├── ActionButton.qml, Pill.qml, Theme.qml (couleurs)
├── etapes/                  ← 3 petits exemples pour apprendre PyQt6 + QML
├── godot/                   ← V2 (jumeau numérique 3D), plus tard
├── scripts/lancer.sh        ← plein écran sur la Pi, sans ROS
├── main.py                  ← lance l'écran en simulation
└── pyproject.toml           ← rend le paquet installable (pip install -e .)
```

## Le principe : un écran, plusieurs « backends »

Le QML n'utilise **que** l'objet `backend`, défini dans `backend.py` :

| Propriétés lues par l'écran | Actions appelées par l'écran |
|---|---|
| `connected`, `mock`, `estop`, `busy` | `stop()` |
| `allEnabled`, `allHomed`, `anyFault` | `setEnabled(bool)` |
| `axes` : position, consigne, état de chaque axe | `home()` |
| `limits` : nom, butées, vitesse max de chaque axe | `clearFaults()` |
| `log` : journal (heure, texte, niveau) | `sendTargets(angles, vitesse %)`, `clearLog()` |

Deux classes remplissent ce contrat :

- `SimulationBackend` (ici) fait semblant d'être le bras ;
- `RosBackend` (dans `eduarm_display`) parle au vrai bras par ROS 2.

L'écran ne sait pas lequel il utilise. Pour en écrire un nouveau, il suffit d'hériter de `ArmBackend`, d'implémenter les 5 méthodes `_cmd_…`, et d'appeler `update_state(...)` quand de nouvelles données arrivent.

## Lancer

**Sur un PC (développement)** :

```bash
pip install -e ".[pc]"         # installe le paquet + PyQt6
python main.py                 # fenêtre 1024 × 600, bras simulé
```

**Sur la Pi (Ubuntu Server 24.04)** :

```bash
sudo apt install -y python3-pyqt6 python3-pyqt6.qtqml python3-pyqt6.qtquick \
  qml6-module-qtquick qml6-module-qtquick-controls qml6-module-qtquick-layouts \
  qml6-module-qtquick-templates qml6-module-qtquick-window qml6-module-qtqml-workerscript
sudo usermod -aG video,render,input $USER       # puis se reconnecter
pip install -e . --break-system-packages         # pour que ROS trouve le paquet
./scripts/lancer.sh                              # plein écran, sans ROS
```

Avec ROS, l'écran est lancé par `ros2 launch eduarm_bringup eduarm.launch.py` (voir `eduarm_main`).

## Utilisation de l'écran

1. **Activer les moteurs** (bouton vert).
2. **Prise d'origine**.
3. Déplacer le **rond jaune** d'un axe, ou utiliser −5 / +5. La ligne de l'axe s'allume en jaune : la consigne est modifiée.
4. **Envoyer** : le bras va aux angles choisis, à la vitesse choisie (Lente, Moyenne ou Rapide).

Sur chaque barre :
- la **barre grise** représente toute la course de l'axe, de la butée min à la butée max ;
- la **zone jaune** et le **trait blanc** montrent la position **réelle** du bras ;
- le **rond jaune** est la **consigne** choisie.

| Bouton ou zone | Rôle |
|---|---|
| Pastille « Bras simulé / Bras connecté / Bras déconnecté » | D'où viennent les données : bras simulé, vrai bras, ou plus rien (programme du bras arrêté) |
| Pastilles « Moteurs » et « Origine » | État des moteurs (actifs ou coupés) et de la prise d'origine |
| **Journal** (en haut à droite) | Dernier message. Un appui ouvre tout l'historique (200 messages). « Alertes » n'affiche que les avertissements (jaune) et les erreurs (rouge) |
| Bandeau sous la barre du haut | L'étape suivante à faire |
| **Activer / Couper les moteurs** | Allume ou coupe les moteurs |
| **Prise d'origine** | Cherche le zéro de chaque axe. À faire après chaque activation |
| Vitesse (Lente, Moyenne, Rapide) | Vitesse des prochains mouvements |
| **Mouvement immédiat** | Le bras bouge dès qu'on relâche le rond, sans appuyer sur Envoyer |
| **Annuler** | Oublie les consignes modifiées à l'écran : les ronds reviennent sur ce que fait le bras |
| **Envoyer (n)** | Envoie les *n* axes modifiés au bras |
| **Case de consigne** d'un axe (« toucher ») | Ouvre un pavé numérique pour taper l'angle voulu. Une valeur hors des butées est refusée |
| **STOP** (en bas à droite) | Arrête tout mouvement, à tout moment, même quand le pavé ou le journal est ouvert |
