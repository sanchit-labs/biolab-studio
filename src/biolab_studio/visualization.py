"""Simple labelled QC figures suitable for project figure folders."""

from __future__ import annotations

from collections import Counter
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

from biolab_studio.bioinformatics.sequences import SequenceRecord, nucleotide_stats


def save_sequence_qc(records: list[SequenceRecord], destination: str | Path) -> Path:
    if not records:
        raise ValueError("At least one sequence record is required")
    lengths = [len(r.sequence) for r in records]
    gc = [
        nucleotide_stats(r.sequence)["gc_percent"]
        for r in records
        if r.molecule_type in {"DNA", "RNA"}
        and nucleotide_stats(r.sequence)["gc_percent"] is not None
    ]
    composition = Counter(
        "".join(r.sequence.upper() for r in records if r.molecule_type in {"DNA", "RNA"})
    )
    fig, axes = plt.subplots(1, 3, figsize=(12, 4))
    axes[0].hist(lengths, bins=min(30, max(1, len(set(lengths)))), color="#2878a8")
    axes[0].set(
        title="Sequence length distribution", xlabel="Length (nt or aa)", ylabel="Record count"
    )
    if gc:
        axes[1].hist(gc, bins=min(20, max(1, len(set(gc)))), color="#338a71")
        axes[1].set(title="GC content", xlabel="GC content (%)", ylabel="Record count")
    else:
        axes[1].text(0.5, 0.5, "No nucleotide records", ha="center", va="center")
        axes[1].set_axis_off()
    bases = [b for b in "ACGTU" if composition[b]]
    axes[2].bar(
        bases or ["No nucleotide data"], [composition[b] for b in bases] or [0], color="#d58c36"
    )
    axes[2].set(title="Nucleotide composition", xlabel="Base", ylabel="Count")
    fig.suptitle("Sequence quality overview")
    fig.tight_layout()
    target = Path(destination)
    target.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(target, dpi=160, bbox_inches="tight")
    plt.close(fig)
    return target
