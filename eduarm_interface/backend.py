"""The contract between the screen (QML) and the rest of the arm.

The QML only uses the properties and slots of ArmBackend. A backend is a
subclass that implements the five `_cmd_*` methods and calls `update_state()`
when it receives new data:

    SimulationBackend   (eduarm_interface.simulation)  fake arm, no ROS
    RosBackend          (eduarm_display, in Eduarm_main) the real arm through ROS 2

`update_state()` and `log_event()` may be called from any thread (for example
the ROS thread): the values are passed to the Qt thread through signals.
"""

import threading
import time

from PyQt6.QtCore import QObject, QTimer, pyqtProperty, pyqtSignal, pyqtSlot

from eduarm_interface.config import AXES

CONNECTION_TIMEOUT_S = 2.0   # no news from the arm for this long -> "Bras déconnecté"
LOG_SIZE = 200                # messages kept in the journal

# Words that make a message a warning or an error in the journal
ERROR_WORDS = ("erreur", "défaut", "indisponible", "déconnecté", "échec")
WARNING_WORDS = ("refus", "stop", "coupé")


def classify(text):
    low = text.lower()
    if any(w in low for w in ERROR_WORDS):
        return "error"
    if any(w in low for w in WARNING_WORDS):
        return "warning"
    return "info"


def default_axes():
    """Axis description used by the QML: name, label, limits, max speed."""
    return [dict(name=n, label=l, min=lo, max=hi, maxSpeed=v) for n, l, lo, hi, v in AXES]


class ArmBackend(QObject):
    changed = pyqtSignal()
    logChanged = pyqtSignal()
    _stateIn = pyqtSignal(object)
    _eventIn = pyqtSignal(str, str)

    def __init__(self, axes=None, mock=False, parent=None):
        super().__init__(parent)
        self._limits = axes or default_axes()
        self._mock = mock
        self._axes = [dict(name=a["name"], position=0.0, target=0.0, enabled=False, homed=False,
                           inPosition=True, alive=False, fault=0) for a in self._limits]
        self._estop = False
        self._busy = ""
        self._last_update = 0.0
        self._connected = False
        self._log = []
        # Latest state received from another thread, not yet applied (see update_state)
        self._pending = None
        self._pending_lock = threading.Lock()
        self._stateIn.connect(self._apply_state)
        self._eventIn.connect(self._add_log)
        self._watchdog = QTimer(self)
        self._watchdog.timeout.connect(self._check_connection)
        self._watchdog.start(250)

    # ------------------------------------------------------------------ for subclasses
    def update_state(self, axes=None, estop=None, busy=None):
        """axes: list of dicts (position, target, enabled, homed, inPosition, alive, fault).

        Only the latest state is kept: if the screen is busy, older states are
        dropped instead of piling up (otherwise the screen falls behind and lags).
        """
        new = dict(axes=axes, estop=estop, busy=busy)
        with self._pending_lock:
            already_waiting = self._pending is not None
            if already_waiting:
                for key, value in new.items():
                    if value is not None:
                        self._pending[key] = value
            else:
                self._pending = new
        if not already_waiting:
            self._stateIn.emit(None)

    def log_event(self, text, level=""):
        """Add a message to the journal. level: "info", "warning" or "error" (guessed if empty)."""
        self._eventIn.emit(text, level or classify(text))

    def _cmd_stop(self):
        raise NotImplementedError

    def _cmd_enable(self, enable):
        raise NotImplementedError

    def _cmd_home(self):
        raise NotImplementedError

    def _cmd_clear_faults(self):
        raise NotImplementedError

    def _cmd_move(self, targets_deg, speeds_dps):
        """targets_deg / speeds_dps: {axis index: value}."""
        raise NotImplementedError

    # ------------------------------------------------------------------ internals
    def _apply_state(self, _):
        with self._pending_lock:
            s, self._pending = self._pending, None
        if s is None:
            return
        self._last_update = time.monotonic()
        before = (self._connected, self._axes, self._estop, self._busy)
        self._connected = True
        if s["axes"] is not None:
            self._axes = s["axes"]
        if s["estop"] is not None:
            self._estop = s["estop"]
        if s["busy"] is not None:
            self._busy = s["busy"]
        # Redraw only if something changed: an arm at rest costs nothing
        if (self._connected, self._axes, self._estop, self._busy) != before:
            self.changed.emit()

    def _add_log(self, text, level):
        entry = dict(time=time.strftime("%H:%M:%S"), text=text, level=level)
        self._log = ([entry] + self._log)[:LOG_SIZE]
        self.logChanged.emit()

    def _check_connection(self):
        connected = time.monotonic() - self._last_update < CONNECTION_TIMEOUT_S
        if connected != self._connected:
            self._connected = connected
            self.log_event("Bras connecté" if connected else "Bras déconnecté")
            self.changed.emit()

    # ------------------------------------------------------------------ properties (read by QML)
    @pyqtProperty(bool, notify=changed)
    def connected(self):
        return self._connected

    @pyqtProperty(bool, constant=True)
    def mock(self):
        return self._mock

    @pyqtProperty(bool, notify=changed)
    def estop(self):
        return self._estop

    @pyqtProperty(str, notify=changed)
    def busy(self):
        """Running action shown on screen (e.g. "Prise d'origine"), empty otherwise."""
        return self._busy

    @pyqtProperty(bool, notify=changed)
    def allEnabled(self):
        return self._connected and all(a["enabled"] and a["alive"] for a in self._axes)

    @pyqtProperty(bool, notify=changed)
    def allHomed(self):
        return self._connected and all(a["homed"] for a in self._axes)

    @pyqtProperty(bool, notify=changed)
    def anyFault(self):
        return any(a["fault"] for a in self._axes)

    @pyqtProperty("QVariantList", notify=changed)
    def axes(self):
        return self._axes

    @pyqtProperty("QVariantList", constant=True)
    def limits(self):
        return self._limits

    @pyqtProperty("QVariantList", notify=logChanged)
    def log(self):
        """Journal, most recent first: [{time, text, level}, ...]"""
        return self._log

    # ------------------------------------------------------------------ actions (called by QML)
    @pyqtSlot()
    def clearLog(self):
        self._log = []
        self.logChanged.emit()

    @pyqtSlot()
    def stop(self):
        self._cmd_stop()

    @pyqtSlot(bool)
    def setEnabled(self, enable):
        self._cmd_enable(enable)

    @pyqtSlot()
    def home(self):
        self._cmd_home()

    @pyqtSlot()
    def clearFaults(self):
        self._cmd_clear_faults()

    @pyqtSlot("QVariantList", float)
    def sendTargets(self, targets_deg, speed_pct):
        targets, speeds = {}, {}
        pct = max(1.0, min(100.0, speed_pct)) / 100.0
        for i, (value, lim) in enumerate(zip(targets_deg, self._limits)):
            targets[i] = min(max(float(value), lim["min"]), lim["max"])
            speeds[i] = lim["maxSpeed"] * pct
        self._cmd_move(targets, speeds)
