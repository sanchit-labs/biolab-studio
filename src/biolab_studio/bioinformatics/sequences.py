"""Validated parsing and lightweight statistics for common sequence formats."""

from __future__ import annotations

import gzip
from collections import Counter
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable, Optional

from Bio import SeqIO
from Bio.SeqUtils import molecular_weight
from Bio.SeqUtils.ProtParam import ProteinAnalysis


@dataclass(frozen=True)
class SequenceRecord:
    identifier: str
    description: str
    sequence: str
    molecule_type: str
    qualities: Optional[tuple[int, ...]] = None


def _open_text(path: Path):
    return (
        gzip.open(path, "rt", encoding="utf-8")
        if path.suffix.lower() == ".gz"
        else path.open("rt", encoding="utf-8")
    )


def infer_type(sequence: str, declared: str = "") -> str:
    seq = sequence.upper()
    if declared.upper() in {"DNA", "RNA", "PROTEIN"}:
        return declared.upper()
    if seq and set(seq) <= set("ACGTUNRYKMSWBDHV-."):
        return "RNA" if "U" in seq and "T" not in seq else "DNA"
    return "PROTEIN"


def parse_sequences(filename: str | Path) -> tuple[list[SequenceRecord], str]:
    """Parse FASTA/FASTQ/GenBank/EMBL; return records and detected format.

    Parsers fail loudly on malformed input. FASTQ quality values are retained as
    Phred scores; no quality is inferred for records without it.
    """
    path = Path(filename)
    name = path.name[:-3] if path.suffix.lower() == ".gz" else path.name
    ext = Path(name).suffix.lower()
    formats = {
        ".fa": "fasta",
        ".fasta": "fasta",
        ".fna": "fasta",
        ".faa": "fasta",
        ".fq": "fastq",
        ".fastq": "fastq",
        ".gb": "genbank",
        ".gbk": "genbank",
        ".genbank": "genbank",
        ".embl": "embl",
    }
    if ext not in formats:
        raise ValueError(f"Unsupported sequence file extension: {ext or '(none)'}")
    fmt = formats[ext]
    records: list[SequenceRecord] = []
    with _open_text(path) as handle:
        for record in SeqIO.parse(handle, fmt):
            seq = str(record.seq).upper()
            if not seq:
                raise ValueError(f"Record {record.id!r} has an empty sequence")
            declared = (
                record.annotations.get("molecule_type", "") if fmt in {"genbank", "embl"} else ""
            )
            quals = record.letter_annotations.get("phred_quality")
            records.append(
                SequenceRecord(
                    record.id,
                    record.description,
                    seq,
                    infer_type(seq, declared),
                    tuple(quals) if quals is not None else None,
                )
            )
    if not records:
        raise ValueError("No sequence records found; check the file format and contents")
    return records, fmt


def fasta_text(records: Iterable[SequenceRecord]) -> str:
    return "".join(
        f">{r.identifier} {r.description}\n"
        + "\n".join(r.sequence[i : i + 70] for i in range(0, len(r.sequence), 70))
        + "\n"
        for r in records
    )


def nucleotide_stats(sequence: str) -> dict:
    seq = sequence.upper().replace("-", "").replace(".", "")
    counts = Counter(seq)
    length = len(seq)
    canonical = sum(counts[b] for b in "ACGTU")
    gc = counts["G"] + counts["C"]
    at = counts["A"] + counts["T"] + counts["U"]
    return {
        "length": length,
        "gc_percent": (100 * gc / canonical) if canonical else None,
        "at_percent": (100 * at / canonical) if canonical else None,
        "composition": dict(counts),
        "ambiguous_count": length - canonical,
        "ambiguous_percent": (100 * (length - canonical) / length) if length else 0.0,
    }


def protein_stats(sequence: str) -> dict:
    seq = sequence.upper().replace("*", "")
    allowed = set("ACDEFGHIKLMNPQRSTVWYBXZJUO")
    invalid = sorted(set(seq) - allowed)
    result = {
        "length": len(seq),
        "composition": dict(Counter(seq)),
        "invalid_symbols": invalid,
        "molecular_weight_da": None,
        "isoelectric_point_estimate": None,
        "hydrophobic_residue_percent": None,
        "molecular_weight_note": "Sequence-based estimate; excludes experimental modifications.",
    }
    if seq and not invalid and set(seq) <= set("ACDEFGHIKLMNPQRSTVWY"):
        analysis = ProteinAnalysis(seq)
        result["molecular_weight_da"] = float(molecular_weight(seq, seq_type="protein"))
        result["isoelectric_point_estimate"] = float(analysis.isoelectric_point())
        result["hydrophobic_residue_percent"] = (
            100 * sum(analysis.count_amino_acids()[aa] for aa in "AVILMFWY") / len(seq)
        )
    return result


def fastq_summary(records: Iterable[SequenceRecord]) -> dict:
    reads = list(records)
    if not reads or any(r.qualities is None for r in reads):
        raise ValueError("FASTQ quality summary requires quality scores for every read")
    scores = [q for r in reads for q in (r.qualities or ())]
    positions: dict[int, list[int]] = {}
    for r in reads:
        for i, q in enumerate(r.qualities or (), start=1):
            positions.setdefault(i, []).append(q)
    return {
        "read_count": len(reads),
        "lengths": [len(r.sequence) for r in reads],
        "mean_quality": sum(scores) / len(scores) if scores else 0,
        "q20_percent": 100 * sum(q >= 20 for q in scores) / len(scores) if scores else 0,
        "q30_percent": 100 * sum(q >= 30 for q in scores) / len(scores) if scores else 0,
        "per_position_mean": {i: sum(qs) / len(qs) for i, qs in positions.items()},
    }
