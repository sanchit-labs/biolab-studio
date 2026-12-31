"""Application entry point."""

from biolab_studio.logging_config import configure_logging, default_log_path
from biolab_studio.ui.main_window import run


def main() -> None:
    configure_logging(default_log_path())
    run()


if __name__ == "__main__":
    main()
