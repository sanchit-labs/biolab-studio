# Scientific methods and conventions

- DNA/RNA GC percentage is `(G + C) / (A + C + G + T/U) × 100`; ambiguous
  symbols are excluded from that denominator and reported separately.
- Protein molecular weight is a Biopython sequence-based estimate for standard
  amino acids. It is not a measured mass and does not account for processing,
  labels, or post-translational modifications.
- Protein isoelectric point is a sequence-derived Biopython estimate; hydrophobic
  residue percentage uses the fixed set A/V/I/L/M/F/W/Y and is a simple
  composition summary, not a structure-based prediction.
- The six-frame ORF finder scans for configured start codons and pairs each with
  the first subsequent in-frame stop. Coordinates are 1-based inclusive on the
  original input sequence, including for reverse-strand hits. The translated
  peptide excludes the terminal stop. These are candidates, not confirmed genes.
- Pairwise alignment uses Biopython `PairwiseAligner`, with affine gap open and
  extension scores. Identity is exact matching columns divided by all alignment
  columns, including gap columns. Global alignment spans both input sequences;
  local alignment reports a high-scoring aligned region.
- Motif search is case-insensitive exact substring matching. It does not expand
  IUPAC ambiguity symbols or infer statistically enriched motifs. Reverse
  complement search is enabled for DNA motifs composed only of A/C/G/T.
- Per-position FASTQ scores are Phred scores as parsed by Biopython. The API
  summary reports read count, lengths, overall mean, Q20/Q30 fractions, and mean
  quality by position. FASTA records have no quality scores and do not receive
  fabricated values.
- QC plots currently show record length distribution and nucleotide-record GC
  and base composition. Mixed record types are not pooled into nucleotide
  metrics.

Always inspect source provenance and biological context before interpreting a
computational prediction as evidence.
