# Biological algorithms

> This page describes the Python app, v0.1.x. For v0.2.0, see
> [`native/README.md`](../native/README.md).

Parsing delegates FASTA, FASTQ, GenBank, and EMBL syntax to Biopython SeqIO.
The aligner is Biopython's dynamic-programming PairwiseAligner. ORFs are found
by direct six-frame codon scans. Exact motif matching uses overlapping substring
search. These choices are suitable for small-to-medium teaching/research inputs
on a CPU and avoid heavyweight models.

ORFs use ATG as the default start and TAA/TAG/TGA as stops. Users needing
alternative genetic codes or organisms should treat this as a limitation: the
current ORF interface uses the standard translation table. Alignment has no
automatic scoring model selection. Reproducible parameters are stored with the
run, and scores should be interpreted in light of the supplied scoring scheme.
