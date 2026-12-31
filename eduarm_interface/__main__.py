"""python -m eduarm_interface [--plein-ecran] : screen in simulation mode."""
import sys

from eduarm_interface.app import create_app, run


def main():
    app = create_app()  # noqa: F841 (must stay alive: the backend creates Qt timers)
    from eduarm_interface.simulation import SimulationBackend
    sys.exit(run(SimulationBackend(), fullscreen="--plein-ecran" in sys.argv))


if __name__ == "__main__":
    main()
