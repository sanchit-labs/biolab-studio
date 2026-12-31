# BioLab Studio

**A local-first desktop workbench for reproducible bioinformatics research.**

`BioLab Studio v0.1.1` · MIT License · Author: Sanchit Kumar Rana

BioLab Studio brings common biological sequence tasks into one lightweight,
cross-platform desktop application. It helps students and researchers organize
sequence projects, inspect biological records, run documented analyses, and
keep the inputs and parameters behind their results traceable.

> **Release status:** v0.1.1 is a working MVP, not a finished product. The
> features listed under "Current Features" are implemented and usable. The
> "Roadmap" section lists what is deliberately not built yet; it is never
> presented as working today.

## Overview

BioLab Studio was built to bridge undergraduate biological sciences and
practical computational research. It gives students, research interns, and
small lab groups a place to work with real sequence data while practicing
Python, bioinformatics algorithms, scientific interpretation, data provenance,
and reproducible reporting — the kind of hands-on evidence a professor,
research supervisor, or hiring manager can actually inspect, not a toy demo.

The application is local-first and designed to run on modest computers: core
sequence management and analysis require no internet connection, no GPU, no
Docker, no paid API, and no administrator access. Public database lookups are
optional. Projects are stored as ordinary folders, JSON metadata, and SQLite,
so research work can be moved, archived, or inspected without any hosted
service.

**Who it's for:** undergraduate students in biotechnology, zoology, botany,
genetics, and bioinformatics; research interns and lab groups organizing
small-to-medium sequence projects; bioinformatics learners studying how
scientific software should record data provenance and analysis choices; and
anyone reviewing a concrete, working example of Python desktop software
applied to biological data.

## Download (macOS)

Each release ships two separate `.dmg` installers — pick the one that matches
your Mac's chip (Apple menu → **About This Mac** → look for "Chip" or
"Processor"):

| Mac type | Download |
| --- | --- |
| Apple Silicon (M1/M2/M3/M4 — shown as "Apple M…") | `BioLab-Studio-v0.1.1-macOS-AppleSilicon.dmg` |
| Intel (shown as a model name like "Intel Core i5/i7/i9") | `BioLab-Studio-v0.1.1-macOS-Intel.dmg` |

Get both from the [Releases page](../../releases). Open the `.dmg` and drag
**BioLab Studio** into the **Applications** shortcut it provides.

- **Supported OS range:** macOS 12 (Monterey) and later.
  - The **Apple Silicon** `.dmg` is compiled and smoke-tested in CI on two
    separate, fresh GitHub-hosted runners (machines other than the
    developer's own) — one on an older and one on a newer macOS release — so
    it's confirmed to actually launch before publishing, not just asserted to.
  - The **Intel** `.dmg` is built and smoke-tested on the maintainer's own
    Intel Mac only: GitHub discontinued free hosted Intel macOS runners, so
    there is currently no third-party machine to CI-verify an Intel build on.
    This is disclosed here rather than silently assumed away.
  - Monterey itself, and any macOS version newer than what's listed above,
    can't be exercised by CI and aren't separately verified; the minimum-OS
    declaration reflects intent, not a test result for every version in that
    range.
- **Unsigned build:** this is an indie, ad-hoc-signed build (no paid Apple
  Developer certificate). On first launch, macOS Gatekeeper will warn that the
  app is from an unidentified developer. Right-click the app → **Open**, or go
  to **System Settings → Privacy & Security → Open Anyway**. This is normal
  for unsigned open-source macOS software.
- A Linux build/installer is not available yet — see Roadmap.

## Download (Windows)

`BioLab-Studio-v0.1.1-Windows-x64.zip` from the [Releases page](../../releases)
— unzip it and run `BioLab Studio.exe`. This is a portable, single-file app,
not an installer: no files are written outside the folder you unzip it into,
and nothing is added to the Start Menu or registry.

- **Supported OS:** Windows 10/11, 64-bit. Built and smoke-tested in CI on a
  fresh GitHub-hosted Windows runner (not the developer's own machine, which
  is a Mac).
- **Unsigned build:** no paid code-signing certificate, so Windows SmartScreen
  will warn "Windows protected your PC" on first run. Click **More info** →
  **Run anyway**. This is normal for unsigned indie software.
- A proper Windows installer (vs. this portable `.exe`) and a Linux build are
  not available yet — see Roadmap.

## ✅ Current Features (v0.1.1)

| Area | Available in v0.1.1 |
| --- | --- |
| Research projects | Create and open portable projects with project metadata, SQLite history, and structured input/results folders. |
| Sequence import | Read FASTA, FASTQ, GenBank, EMBL, and gzip-compressed versions; preserve source files, SHA-256 digests, and import timestamps. |
| Sequence records | Browse, filter, inspect, and export records as FASTA. Show nucleotide composition and ambiguity summaries, or protein composition and sequence-based estimates. |
| Molecular sequence analysis | Calculate DNA/RNA complements, reverse complements, transcription, codon counts, and translation; estimate protein molecular weight and isoelectric point for standard amino acids. |
| ORF analysis | Scan all six frames for candidate start-to-stop ORFs, translate candidates, and report strand, frame, and 1-based inclusive coordinates. |
| Pairwise alignment | Run global or local alignment with configurable scoring through the Python API. Identity is defined as exact matches divided by all alignment columns, including gaps. |
| Motif search | Find overlapping exact matches and reverse-complement DNA matches. This is exact matching, not statistical motif discovery. |
| Quality and figures | Summarize sequence lengths, GC content, and nucleotide composition in a labelled PNG figure. A FASTQ summary API also reports read counts, length distributions, mean Phred quality, Q20/Q30, and per-position means. |
| Public databases | Search UniProt or fetch a user-entered NCBI accession when online. Exact requests are cached in the open project's SQLite file and marked as cached. |
| Research reports | Export project metadata, sequence inventory, input hashes, and analysis parameters to portable HTML. |

## 🔭 Roadmap — Coming Soon

These are explicitly **not** implemented yet. Sidebar entries for them are
marked **planned** in the app and never presented as finished tools.

- Multiple sequence alignment (MAFFT integration)
- Phylogenetic tree construction and visualization
- BLAST+ execution against local or remote databases
- Statistical motif discovery (beyond today's exact/reverse-complement search)
- A proper Windows installer and a Linux build/installer (a portable Windows
  `.exe` is already available — see Download above)
- **Native in-app browsing and import of research papers and public sequence
  records directly from online sources.** This is the next major feature
  planned. Unlike the current optional, user-initiated database lookups, this
  will add first-class literature/sequence discovery inside the app itself —
  which means **BioLab Studio will move from a strictly local-first tool
  toward a hybrid local/online one** once this ships. That trade-off is
  intentional and will be documented clearly in the release notes when it
  lands, not quietly introduced.

## What it does not claim

BioLab Studio is a research and learning tool, not a clinical application. A
predicted ORF is not a confirmed gene, and a sequence-based protein property is
not an experimental measurement. Users should review biological context,
organism, genetic code, sequence provenance, and algorithm parameters before
interpreting outputs.

## Quick start (run from source)

Python 3.9 or later is required. From the project directory:

```bash
python3 -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
python -m pip install -r requirements-lock.txt
python -m pip install --no-deps .
biolab-studio
```

See the [installation guide](docs/installation.md) for development setup and
platform notes.

## Reproducibility and project layout

An example project looks like this:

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

Imported source files are copied into the project rather than silently replaced.
Their hashes, record counts, and import times are stored alongside sequence
records. Analysis rows retain their type, input summary, parameters, result, and
timestamp. Reports export a readable summary of this record.

## Scientific notes

- GC percentage excludes ambiguous bases from its denominator; ambiguous symbols are counted separately.
- ORF coordinates are 1-based inclusive on the original input sequence, including reverse-strand candidates. The terminal stop is not included in the translated peptide.
- Pairwise identity counts exact matches over every alignment column, including gaps.
- Protein molecular weight and isoelectric point are sequence-based estimates for standard amino acids.
- Exact motif search does not expand IUPAC ambiguity symbols or infer motifs from enrichment.
- FASTA records have no quality values; BioLab Studio does not invent them.
- Public database results are snapshots. Cached results may be old and are shown as cached.

See [scientific methods](docs/scientific_methods.md), [algorithms](docs/biological_algorithms.md),
[data sources](docs/data_sources.md), and the [user guide](docs/user_guide.md).

## Development and checks

```bash
python -m pytest
ruff check src tests
ruff format --check src tests
```

CI runs unit tests and lint on every push (Ubuntu, Python 3.9 and 3.13). Tagged
releases (`v*`) additionally trigger a macOS build-and-release workflow that
compiles, smoke-tests, and packages the Apple Silicon `.dmg` installer on two
GitHub-hosted runners, and a separate Windows build-and-release workflow that
does the same for the portable `.exe` on a GitHub-hosted Windows runner; the
Intel `.dmg` is built and smoke-tested the same way locally, for the reason
noted in the Download section above. For architecture details and known
limits, see [docs/architecture.md](docs/architecture.md)
and [docs/troubleshooting.md](docs/troubleshooting.md).

## Public data and privacy

NCBI and UniProt requests send the entered accession or query to those public
services. Avoid sending private or unpublished sequences as search terms. Users
remain responsible for following each database's current usage and attribution
guidance. BioLab Studio does not bundle biological datasets.

## License and attribution

BioLab Studio source code is released under the [MIT License](LICENSE). Third-party
packages and any biological records retrieved from public databases remain under
their respective licenses and terms. NCBI and UniProt are credited in
[docs/data_sources.md](docs/data_sources.md).

For citation metadata, see [CITATION.cff](CITATION.cff).
