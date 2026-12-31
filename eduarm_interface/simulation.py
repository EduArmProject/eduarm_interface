"""Simulation backend: pretends to be the arm, without ROS or CAN.

Used to develop the screen on any PC: `python main.py`.
"""

import time

from PyQt6.QtCore import QTimer

from eduarm_interface.backend import ArmBackend

PERIOD_S = 0.05            # 20 updates per second
HOMING_DURATION_S = 1.5


class SimulationBackend(ArmBackend):
    def __init__(self, axes=None):
        super().__init__(axes, mock=True)
        n = len(self._limits)
        self._pos = [0.0] * n
        self._target = [0.0] * n
        self._speed = [0.0] * n
        self._enabled = False
        self._homed = False
        self._homing_end = None
        self._timer = QTimer(self)
        self._timer.timeout.connect(self._step)
        self._timer.start(int(PERIOD_S * 1000))
        self.log_event("Simulation démarrée")

    # ------------------------------------------------------------------ commands
    def _cmd_stop(self):
        self._target = list(self._pos)
        self._homing_end = None
        self.log_event("STOP")

    def _cmd_enable(self, enable):
        self._enabled = enable
        self._target = list(self._pos)
        self.log_event("Moteurs activés" if enable else "Moteurs coupés")

    def _cmd_home(self):
        if not self._enabled:
            self.log_event("Origine refusée : moteurs coupés")
            return
        self._homing_end = time.monotonic() + HOMING_DURATION_S
        self.log_event("Prise d'origine…")

    def _cmd_clear_faults(self):
        self.log_event("Défauts effacés")

    def _cmd_move(self, targets_deg, speeds_dps):
        if not self._enabled:
            self.log_event("Consigne refusée : moteurs coupés")
            return
        for i, t in targets_deg.items():
            self._target[i] = t
            self._speed[i] = speeds_dps[i]
        self.log_event("Consigne envoyée")

    # ------------------------------------------------------------------ simulation
    def _step(self):
        busy = ""
        if self._homing_end:
            busy = "Prise d'origine"
            if time.monotonic() >= self._homing_end:
                self._homing_end = None
                self._pos = [0.0] * len(self._pos)
                self._target = list(self._pos)
                self._homed = True
                busy = ""
                self.log_event("Origine faite")
        for i in range(len(self._pos)):
            if self._enabled and self._speed[i] > 0:
                step = self._speed[i] * PERIOD_S
                err = self._target[i] - self._pos[i]
                self._pos[i] = self._target[i] if abs(err) <= step else self._pos[i] + (step if err > 0 else -step)
        axes = [dict(name=lim["name"], position=self._pos[i], target=self._target[i], enabled=self._enabled,
                     homed=self._homed, inPosition=abs(self._target[i] - self._pos[i]) < 0.05,
                     alive=True, fault=0)
                for i, lim in enumerate(self._limits)]
        self.update_state(axes=axes, estop=False, busy=busy)
