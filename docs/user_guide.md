# User guide

> This page describes the Python app, v0.1.x. For v0.2.0, see
> [`native/README.md`](../native/README.md).

1. Choose **Create project**. BioLab Studio creates a portable folder containing
   `project.json`, `project.sqlite`, and input/results/figures/reports folders.
2. Use **Import sequence files** to add FASTA, FASTQ, GenBank, EMBL, or gzip
   files. The original input is copied into the project and its SHA-256 digest,
   import time, and record count are recorded. A repeated filename is given a
   digest suffix instead of replacing an earlier input.
3. Select a record to inspect its sequence and basic composition statistics.
   Search filters identifiers and descriptions. Export selected records to FASTA.
4. Use the ORF finder, pairwise alignment, or exact motif search tabs. Analyses
   are added to the SQLite history when a project is open.
5. Save a sequence QC figure or an HTML project report from the dashboard. The
   HTML report contains project metadata, input file digests, sequence inventory,
   and recorded analysis parameters.
6. Copy or back up the project folder to move it. Keep `project.sqlite` closed
   in the application before copying if a recent write may still be in progress.

Database access is optional and requires internet for the first request. Exact
repeat requests are cached in the active project's SQLite file and marked as
cached in the displayed result. NCBI and UniProt responses include retrieval
metadata. Avoid sending sensitive or unpublished sequence data to public services.

## Implemented and planned

Implemented: local project creation/open, sequence import and filtering, FASTA
export, sequence statistics, six-frame ORFs, pairwise global/local alignment
through the API (global in the initial GUI), exact motif search, basic QC PNG,
HTML project report, and one-shot NCBI/UniProt lookup.

Not implemented yet: rich FASTQ per-position plots in the GUI, motif logos,
multiple alignment and conservation UI, BLAST/MAFFT execution, a full expression
analysis workflow, database result caching, asynchronous UI jobs, PDF reports,
and packaged installers. Navigation entries for future areas return to the
dashboard or sequence view and must not be interpreted as implemented modules.
