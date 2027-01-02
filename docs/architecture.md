# Architecture

> This page describes the Python app, v0.1.x. For v0.2.0, see
> [`native/README.md`](../native/README.md).

- `ui/`: PySide6 interface. It calls package functions and stores user-visible
  outputs in the active project.
- `bioinformatics/`: parsing, statistics, ORFs, alignment, motifs, and
  conservation functions. These functions do not depend on Qt.
- `core/projects.py`: portable project layout, SQLite repositories, and source
  file provenance.
- `databases/public.py`: optional public HTTPS clients using Python's standard
  library.
- `visualization.py` and `reporting.py`: deterministic project outputs.

Each project keeps metadata in readable JSON and records/analysis history in
SQLite. Original input files are copied under `input/`; imported source hashes
are retained in the database. Analyses store their kind, parameters, result,
input summary, and timestamp. Large data are not embedded in JSON analysis rows.

The implementation favors Biopython's parsers and pairwise alignment engine.
Local sequence tools can run without remote services. The GUI currently runs
network lookups synchronously; long operations can temporarily block the window.
Background task execution and cancellation are planned before scaling to large
inputs.
