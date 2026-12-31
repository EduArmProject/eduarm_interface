"""Starts the screen with a given backend.

    from eduarm_interface.app import run
    run(backend, fullscreen=True)
"""

import os
import sys

QML_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "qml")


def create_app(argv=None):
    """Create the Qt application. Must be called BEFORE creating the backend."""
    os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Basic")
    from PyQt6.QtGui import QGuiApplication
    return QGuiApplication.instance() or QGuiApplication(argv if argv is not None else sys.argv)


def load(backend, fullscreen=False):
    """Load Main.qml with `backend`. Returns the QML engine (keep a reference to it)."""
    from PyQt6.QtQml import QQmlApplicationEngine

    engine = QQmlApplicationEngine()
    engine.rootContext().setContextProperty("backend", backend)
    engine.rootContext().setContextProperty("startFullscreen", bool(fullscreen))
    engine.load(os.path.join(QML_DIR, "Main.qml"))
    if not engine.rootObjects():
        raise RuntimeError("Main.qml could not be loaded (see the QML errors above)")
    return engine


def _quit_on_signals(app):
    """Ctrl+C / systemd stop / end of ros2 launch must close the screen.

    Qt's event loop blocks Python signal handlers, so a timer gives Python
    a chance to run them regularly.
    """
    import signal

    from PyQt6.QtCore import QTimer

    for sig in (signal.SIGINT, signal.SIGTERM):
        signal.signal(sig, lambda *_: app.quit())
    timer = QTimer(app)
    timer.timeout.connect(lambda: None)
    timer.start(200)
    return timer


def run(backend, fullscreen=False):
    """Show the screen and block until it is closed. Returns the exit code."""
    app = create_app()
    engine = load(backend, fullscreen)
    _timer = _quit_on_signals(app)  # noqa: F841 (keep a reference)
    code = app.exec()
    del engine          # close the screen BEFORE the backend is destroyed
    return code
