# Troubleshooting

> This page describes the Python app, v0.1.x. For v0.2.0, see
> [`native/README.md`](../native/README.md).

- **PySide6 installation fails on an older Mac:** create the environment with a
  Python version supported by the available PySide6 wheel for Intel macOS. The
  system's Python 3.9 may be too old for current package wheels on some OS
  releases. No app installer is provided yet.
- **Unsupported file extension:** use a recognized FASTA (`.fa`, `.fasta`,
  `.fna`, `.faa`), FASTQ (`.fq`, `.fastq`), GenBank (`.gb`, `.gbk`, `.genbank`),
  or EMBL (`.embl`) suffix. A `.gz` suffix is supported after those extensions.
- **No records found or parse error:** inspect the file header and sequence
  quality/record structure. BioLab Studio reports parser failures rather than
  dropping records silently.
- **Database request failed:** check internet access and try later. Local project
  and sequence features do not require the public databases.
- **Large inputs make the window slow:** analyses currently run in the GUI
  thread. Work on smaller subsets until background task support is added.
