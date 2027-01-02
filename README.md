# BioLab Studio

**A desktop workbench for reproducible bioinformatics research.**

`BioLab Studio v0.2.0` · MIT License · Author: Sanchit Kumar Rana

BioLab Studio brings common biological sequence tasks into one lightweight
desktop application for macOS and Windows. It helps students and researchers
organize projects, find papers and public records, inspect sequences, and run
documented analyses.

> **Release status:** v0.2.0 is a working early release, not a finished
> product. The features listed under "Current Features" are implemented and
> usable. The "Roadmap" section lists what is not built yet, including a few
> v0.1.1 features that have not been carried over.

## Two versions in this repository

| Version | Code | What it is |
| --- | --- | --- |
| **v0.2.0** | [`native/`](native/README.md) | The current app, rewritten in C++17 and Qt Quick. |
| v0.1.x | `src/`, `tests/`, `packaging/`, `scripts/` | The earlier Python app (PySide6 and Biopython). Its [v0.1.1 downloads](../../releases/tag/v0.1.1) stay available. |

## Overview

BioLab Studio was built to bridge undergraduate biological sciences and
practical computational research. It gives students, research interns, and
small lab groups a place to work with real sequence data while practicing
bioinformatics algorithms, scientific interpretation, data provenance,
and reproducible reporting — the kind of hands-on evidence a professor,
research supervisor, or hiring manager can actually inspect, not a toy demo.

Sequence import, analysis, and project management run on your own computer and
need no internet connection, GPU, Docker, paid API, or account. Projects are
stored as ordinary folders, JSON metadata, and SQLite, so research work can be
moved, archived, or inspected without any hosted service.

Since v0.2.0 the app can also search papers and public sequence records
online. That makes it a **hybrid local/online** tool, where v0.1.x was strictly
local-first. What it sends is described under
[Public data and privacy](#public-data-and-privacy).

**Who it's for:** undergraduate students in biotechnology, zoology, botany,
genetics, and bioinformatics; research interns and lab groups organizing
small-to-medium sequence projects; bioinformatics learners studying how
scientific software should record data provenance and analysis choices; and
anyone reviewing a concrete, working example of desktop software
applied to biological data.

## Download (macOS)

Pick the installer that matches your Mac's chip (Apple menu → **About This
Mac** → look for "Chip" or "Processor"):

| Mac type | Download |
| --- | --- |
| Apple Silicon (shown as "Apple M…") | `BioLab-Studio-v0.2.0-macOS-AppleSilicon.dmg` |
| Intel (shown as a name like "Intel Core i5/i7/i9") | `BioLab-Studio-v0.2.0-macOS-Intel.dmg` |

Get both from the [Releases page](../../releases). Open the `.dmg` and drag
**BioLab Studio** into the **Applications** shortcut it provides. This replaces
an earlier BioLab Studio in that folder, so rename the old app first if you
want to keep both.

- **Supported OS:** macOS 12.7 (Monterey) or later.
- **Unsigned build:** the app is ad hoc signed and not notarized (no paid Apple
  Developer certificate), so macOS will warn about it the first time. Try to
  open the app once, then go to **System Settings → Privacy & Security → Open
  Anyway**. On macOS 12 this is **System Preferences → Security & Privacy**.

## Download (Windows)

`BioLab-Studio-v0.2.0-Windows-x64.zip` from the [Releases page](../../releases).
Extract the whole zip, then run `bin\biolab-studio.exe` inside the
**BioLab Studio** folder. Keep the folder together, because the app needs the
files around it. There is no installer and nothing is added to the Start Menu.

- **Supported OS:** Windows 11, or Windows 10 version 1809 or later, 64-bit.
- **Unsigned build:** there is no paid code-signing certificate, so SmartScreen
  may warn "Windows protected your PC" on first run. Click **More info** →
  **Run anyway**.

A Windows installer and a Linux build are not available yet (see Roadmap).

## ✅ Current Features (v0.2.0)

| Area | Available in v0.2.0 |
| --- | --- |
| Overview | Recent projects, recent activity, and quick actions on one page. |
| Research projects | Create and open portable project folders. Save PDF documents, notes, and citations in them. Projects made with v0.1.x open too. |
| Sequence import | Read FASTA, FASTQ, GenBank, EMBL, and gzip-compressed versions up to 20 MB, or paste a sequence. The format is recognized from the content. Sequences stay open for the session and are **not** saved into the project yet. |
| Sequence Explorer | Browse, filter, and inspect records with their organism, accession, and source, see the mean quality of a FASTQ file, and copy records as FASTA. |
| Composition | Nucleotide or residue counts, GC content, and ambiguity counts. |
| Convert | Transcribe, complement, reverse complement, and translate in three frames. Keep a result as a new sequence. |
| ORF analysis | Scan all six frames for candidate start-to-stop ORFs, and report strand, frame, and coordinates. |
| Motif search | Find overlapping exact matches on the strand shown. This is not statistical motif discovery. |
| Pairwise alignment | Global or local alignment of two sequences. |
| Public databases | Search NCBI Nucleotide, Protein, and Gene, UniProtKB, and ENA by keyword, or look up an accession in those, NCBI BioSample, or DDBJ. Nucleotide and protein results open as sequences. |
| Literature | Search Europe PMC by keyword, or PubMed by keyword, author, journal, or PMID, with a year filter. Read abstracts, and read open-access papers in full inside the app. |
| Interface | Light and dark themes, reduced motion, a collapsible sidebar, search from the toolbar, and keyboard shortcuts. |

## 🔭 Roadmap

These are **not** in v0.2.0.

Available in v0.1.1 and still to be carried over:

- Saving imported sequences in the project, with a copy of the source file and
  its SHA-256 digest
- A saved analysis history and the HTML report
- Exporting FASTA to a file, and the sequence summary figure
- Protein molecular weight, isoelectric point, and hydrophobic share
- Reverse-complement motif matches
- Cached database results

Never built so far:

- Multiple sequence alignment (MAFFT integration)
- Phylogenetic tree construction and visualization
- BLAST+ execution against local or remote databases
- Statistical motif discovery
- A Windows installer and a Linux build

## What it does not claim

BioLab Studio is a research and learning tool, not a clinical application. A
predicted ORF is not a confirmed gene, and a sequence-based protein property is
not an experimental measurement. Users should review biological context,
organism, genetic code, sequence provenance, and algorithm parameters before
interpreting outputs.

## Build from source

The app needs CMake 3.24 or newer, Qt 6.8 or newer, and a C++17 compiler. On
macOS:

```bash
cd native
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=/path/to/Qt/6.8.3/macos
cmake --build build
ctest --test-dir build --output-on-failure
```

[`native/README.md`](native/README.md) has the Windows steps and the full list
of requirements.

To run the Python app (v0.1.x) instead, use Python 3.9 or later from the
repository folder:

```bash
python3 -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
python -m pip install -r requirements-lock.txt
python -m pip install --no-deps .
biolab-studio
```

See its [installation guide](docs/installation.md) for development setup.

## Project layout

A project is a folder like this:

```text
My_Sequence_Project/
├── project.json
├── project.sqlite
├── input/
│   ├── sequences/
│   └── datasets/
├── processed/
├── results/
├── figures/
└── reports/
```

Documents, notes, and citations are saved in the project. A project made with
v0.1.x shows how many sequences and analyses it holds, but v0.2.0 cannot list
them yet. Its original files are still in `input/` and can be imported again.
The tables for documents, notes, and citations are added the first time you use
them in an older project, after a backup copy of its database has been saved.

## Scientific notes

These describe v0.2.0. Some differ from v0.1.1, so compare results between the
two with care.

- GC percentage is G + C divided by the full sequence length, so ambiguous bases lower it. They are also counted separately.
- ORFs run from ATG to the first in-frame stop, using the standard genetic code. The minimum length is in codons and includes the stop. Coordinates are 1-based inclusive on the original sequence, including for the reverse strand.
- Alignment scores are fixed: match +1, mismatch −1, gap −2. Identity counts exact matches over the columns where neither sequence has a gap.
- Exact motif search does not expand IUPAC ambiguity symbols or infer motifs from enrichment.
- FASTA records have no quality values; BioLab Studio does not invent them.
- Public records are shown as the database returned them at that moment.

See [scientific methods](docs/scientific_methods.md) and
[data sources](docs/data_sources.md). The [algorithms](docs/biological_algorithms.md)
page and [user guide](docs/user_guide.md) describe v0.1.x.

## Development and checks

```bash
ctest --test-dir native/build --output-on-failure   # v0.2.0
python -m pytest                                    # v0.1.x
ruff check src tests
ruff format --check src tests
```

Pushes that change `native/` are built and tested on Apple Silicon and Windows
machines hosted by GitHub, and the Python app is tested on every push. The same
workflow can install a release's files on fresh machines and check that the app
opens: Apple Silicon on macOS 15 and 26, Intel on macOS 15, and Windows Server.
It does not cover macOS 12 to 14 on Apple Silicon.

## Public data and privacy

Searches send your query, or the accession you entered, to the service you
chose: NCBI, UniProt, ENA, DDBJ, or Europe PMC. Opening a record or paper sends
its identifier. While the app is open it also contacts NCBI about every
30 seconds, only to show whether the service can be reached. Your sequences,
projects, and documents are never uploaded. Avoid sending private or unpublished sequences as search
terms. Users remain responsible for following each service's current usage and
attribution guidance. BioLab Studio does not bundle biological datasets.

## License and attribution

BioLab Studio source code is released under the [MIT License](LICENSE). Third-party
packages and any biological records retrieved from public databases remain under
their respective licenses and terms. The v0.2.0 downloads include Qt 6.8.3 under
the LGPLv3; its license texts are in [`native/licenses`](native/licenses) and in
each download. The databases are credited in
[docs/data_sources.md](docs/data_sources.md).

For citation metadata, see [CITATION.cff](CITATION.cff).
