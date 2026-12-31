"""Sequence analysis algorithms with explicit coordinate and identity conventions."""

from __future__ import annotations

from collections import Counter
from dataclasses import dataclass
from typing import Iterable

from Bio.Align import PairwiseAligner
from Bio.Seq import Seq


@dataclass(frozen=True)
class ORF:
    strand: str
    frame: int
    start: int  # 1-based inclusive coordinate on the input sequence
    end: int  # 1-based inclusive coordinate on the input sequence
    nucleotide_length: int
    protein: str


def find_orfs(
    sequence: str,
    minimum_aa: int = 30,
    start_codons: Iterable[str] = ("ATG",),
    stop_codons: Iterable[str] = ("TAA", "TAG", "TGA"),
) -> list[ORF]:
    """Find start-to-stop ORFs across six frames; report 1-based inclusive coordinates.

    Each start codon is paired with the first downstream in-frame stop. Ambiguous
    codons are allowed by translation but cannot act as start or stop codons.
    """
    seq = sequence.upper().replace("U", "T")
    starts, stops = set(start_codons), set(stop_codons)
    found: list[ORF] = []
    for strand, strand_seq in (("+", seq), ("-", str(Seq(seq).reverse_complement()))):
        for offset in range(3):
            frame = offset + 1
            codons = [strand_seq[i : i + 3] for i in range(offset, len(strand_seq) - 2, 3)]
            for i, codon in enumerate(codons):
                if codon not in starts:
                    continue
                stop_i = next((j for j in range(i + 1, len(codons)) if codons[j] in stops), None)
                if stop_i is None or stop_i - i < minimum_aa:
                    continue
                aa = str(Seq("".join(codons[i:stop_i])).translate())
                local_start = offset + i * 3
                local_end = offset + (stop_i + 1) * 3 - 1
                if strand == "+":
                    start, end = local_start + 1, local_end + 1
                else:
                    start, end = len(seq) - local_end, len(seq) - local_start
                found.append(ORF(strand, frame, start, end, len(aa) * 3, aa))
    return sorted(found, key=lambda x: (x.start, x.end, x.strand))


def pairwise_alignment(
    seq_a: str,
    seq_b: str,
    mode: str = "global",
    match: float = 2,
    mismatch: float = -1,
    gap_open: float = -5,
    gap_extend: float = -0.5,
) -> dict:
    if mode not in {"global", "local"}:
        raise ValueError("Alignment mode must be 'global' or 'local'")
    if not seq_a or not seq_b:
        raise ValueError("Both sequences must be non-empty")
    aligner = PairwiseAligner()
    aligner.mode = mode
    aligner.match_score, aligner.mismatch_score = match, mismatch
    aligner.open_gap_score, aligner.extend_gap_score = gap_open, gap_extend
    alignment = aligner.align(seq_a.upper(), seq_b.upper())[0]
    a, b = str(alignment[0]), str(alignment[1])
    pairs = [(x, y) for x, y in zip(a, b) if x != "-" and y != "-"]
    matches = sum(x == y for x, y in pairs)
    mismatches = len(pairs) - matches
    gaps = sum(x == "-" or y == "-" for x, y in zip(a, b))
    length = len(a)
    return {
        "mode": mode,
        "aligned_a": a,
        "aligned_b": b,
        "score": float(alignment.score),
        "alignment_length": length,
        "matches": matches,
        "mismatches": mismatches,
        "gap_columns": gaps,
        "identity_percent": 100 * matches / length if length else 0,
        "identity_definition": "Exact matches divided by all alignment columns, including gap columns.",
    }


def motif_hits(sequence: str, motif: str, reverse_complement: bool = False) -> list[dict]:
    seq, query = sequence.upper(), motif.upper()
    if not query:
        raise ValueError("Motif cannot be empty")
    patterns = [("+", query)]
    if reverse_complement and set(query) <= set("ACGT"):
        rc = str(Seq(query).reverse_complement())
        if rc != query:
            patterns.append(("-", rc))
    hits = []
    for strand, pattern in patterns:
        pos = 0
        while True:
            pos = seq.find(pattern, pos)
            if pos < 0:
                break
            hits.append(
                {
                    "start": pos + 1,
                    "end": pos + len(pattern),
                    "strand": strand,
                    "matched_sequence": pattern,
                }
            )
            pos += 1
    return sorted(hits, key=lambda h: (h["start"], h["strand"]))


def conservation(sequences: Iterable[str]) -> list[dict]:
    rows = [s.upper() for s in sequences]
    if not rows:
        return []
    if len({len(s) for s in rows}) != 1:
        raise ValueError("Conservation requires aligned sequences of equal length")
    output = []
    for i, column in enumerate(zip(*rows), start=1):
        counts = Counter(column)
        residue, count = counts.most_common(1)[0]
        output.append(
            {
                "position": i,
                "consensus": residue,
                "conservation_percent": 100 * count / len(rows),
                "counts": dict(counts),
            }
        )
    return output
