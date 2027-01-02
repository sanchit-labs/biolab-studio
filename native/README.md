# BioLab Studio (native)

The C++17 and Qt Quick version of **BioLab Studio**, release **v0.2.0**, for macOS and Windows.

## What it does

- Research projects: create, open and inspect project folders (`project.json` plus `project.sqlite`), with documents, notes and citations.
- Sequences: import FASTA, FASTQ, GenBank and EMBL files (gzip included), view them, and run composition, translation, ORF, motif and alignment analyses. Imported sequences stay open for the session; they are not written into the project yet.
- Databases: search NCBI, UniProt, ENA and DDBJ and load records into the workspace.
- Literature: search PubMed and Europe PMC and read open-access full text.

Searching needs an internet connection. Everything else works offline.

## Requirements

- CMake 3.24 or newer
- Qt 6.8 or newer with Core, Gui, Qml, Quick, QuickControls2, QuickDialogs2, Network, Sql and Test
- A C++17 compiler
- zlib: the system copy on macOS, the copy inside Qt on Windows

## Build on macOS

Run from this directory. The deployment target is macOS 12.7.

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=/path/to/Qt/6.8.3/macos
cmake --build build
ctest --test-dir build --output-on-failure
```

Run `macdeployqt build/biolab-studio.app -qmldir=qml` before copying the app to another Mac.

## Build on Windows

Install Qt 6.8 for Windows (MSVC 2022, MinGW or LLVM-MinGW) and its matching compiler, then run from this directory in that compiler's command prompt:

```bat
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=C:\Qt\6.8.3\msvc2022_64
cmake --build build
set PATH=C:\Qt\6.8.3\msvc2022_64\bin;%PATH%
ctest --test-dir build --output-on-failure
cmake --install build --prefix dist
```

The install step puts the program in `dist\bin` together with the Qt libraries and QML modules it needs.

## Project compatibility

`LegacyProjectReader` opens projects made by earlier versions. It requires `project.json` and `project.sqlite`, checks the `sequences` and `analyses` tables, and never writes to either file. Documents, notes and citations need extra tables. They are added the first time those features are used in an older project, after a backup copy of the database has been saved beside it.
