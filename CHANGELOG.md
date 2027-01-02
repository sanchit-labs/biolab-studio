# Changelog

## 0.2.0 (2027-01-02)

A rewrite as a native C++17 and Qt Quick app, in `native/`. The Python app in
`src/` stays as the v0.1.x line.

Added

- Official Windows support, alongside Intel and Apple Silicon Macs.
- Redesigned interface with an Overview page, light and dark themes, reduced
  motion, a collapsible sidebar, toolbar search, and keyboard shortcuts.
- Literature search in PubMed and Europe PMC, with an in-app reader for
  open-access papers.
- Keyword search in NCBI Nucleotide, Protein, and Gene, UniProtKB, and ENA, and
  accession lookup in NCBI BioSample and DDBJ.
- PDF documents, notes, and citations saved in projects.
- Pasting sequences, a sequence viewer, and the Convert tool.
- Local alignment in the app.

Fixed

- Online searches no longer freeze the window.
- Records that share an identifier can be selected separately.
- Protein accessions have their own NCBI search.
- Results are shown as tables instead of raw JSON.
- `.gbff`, `.ffn`, `.frn`, `.seq`, and `.txt` files can be imported.
- Sidebar entries for unfinished features are gone.

Changed

- Alignment scores are fixed at match +1, mismatch -1, gap -2. Identity ignores
  gap columns.
- GC content is divided by the full sequence length.
- The ORF minimum is counted in codons and includes the stop. The default is 25.

Not carried over from 0.1.1

- Saving imported sequences in the project, with source copies and SHA-256
  digests.
- Saved analysis history, the HTML report, the summary figure, FASTA export to a
  file, and cached database results.
- Molecular weight, isoelectric point, hydrophobic share, and reverse-complement
  motif matches.
- The Python API, including codon counts and custom alignment scores.

## 0.1.1

- Fix Intel macOS startup on Python 3.9 and publish corrected macOS app builds.


## 0.1.0

- Initial desktop MVP with local projects, sequence import, statistics, ORF search,
  pairwise alignment, motif search, and optional NCBI/UniProt lookups.
