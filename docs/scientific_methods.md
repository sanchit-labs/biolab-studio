# Scientific methods and conventions

## v0.2.0

- GC percentage is `(G + C) / sequence length × 100`. Ambiguous symbols count
  towards the length, so they lower the percentage. They are also reported
  separately.
- Translation uses the standard genetic code. A codon that contains an ambiguous
  symbol becomes `X`, and bases left over at the end are dropped.
- The ORF finder scans all six frames and pairs every ATG with the first
  in-frame stop after it, so one stop can appear in several nested candidates.
  The minimum length is in codons and includes the start and the stop.
  Coordinates are 1-based inclusive on the original sequence, including for the
  reverse strand. These are candidates, not confirmed genes.
- Global alignment is Needleman-Wunsch and local alignment is Smith-Waterman.
  Scores are fixed at match +1, mismatch −1, and gap −2 for every gap position.
  Identity is exact matches divided by the columns where neither sequence has a
  gap. The two lengths multiplied together must stay under 50 million.
- Motif search is case-insensitive exact matching, including overlapping hits,
  on the strand shown.
- FASTQ quality is the mean Phred score over the file. Records whose sequence
  and quality lengths differ are skipped.

## v0.1.x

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
