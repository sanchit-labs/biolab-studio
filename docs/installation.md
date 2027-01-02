# Installation

> This page describes the Python app, v0.1.x. For v0.2.0, see
> [`native/README.md`](../native/README.md).

## Supported environment

BioLab Studio targets Python 3.9 or newer on Windows x64 and macOS. The Qt
Essentials wheel is the largest dependency. No GPU, administrator access,
external command-line tool, or network connection is needed for local project
management and sequence analyses. The Python 3.9 environment used for this
release installed the Intel-compatible macOS 12 universal Qt wheel and passed a
desktop-window initialization smoke check. Packaged installers are not yet
provided.

## Install from source

```bash
python3 -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
python -m pip install --upgrade pip
python -m pip install -r requirements-lock.txt
python -m pip install --no-deps .
biolab-studio
```

On Intel macOS 12.7.6, the following command creates a native x86_64 Finder app
bundle in the project folder. PyInstaller embeds the Python runtime, Qt, and
application dependencies, and ad-hoc signs the local app bundle.

```bash
bash scripts/build_macos_app.sh
```

Then open `BioLab Studio.app` in Finder. It does not rely on an active virtual
environment when launched. Build on each target architecture; this builder
explicitly targets Intel x86_64.

For a runtime-only install, use `python -m pip install -r requirements.txt`
followed by `python -m pip install --no-deps .`. Build-time PyInstaller produces
the native macOS bundle. BLAST+ and MAFFT are
optional and are only detected for display; integration is not yet implemented.

## Development checks

```bash
pytest
ruff check src tests
```

Use a Python version with compatible wheels on older Intel macOS systems; do
not copy a packaged application built for another architecture.
