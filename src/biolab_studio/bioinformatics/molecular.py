"""Basic DNA/RNA transcription and translation utilities."""

from __future__ import annotations

from collections import Counter

from Bio.Seq import Seq


def nucleotide_analysis(sequence: str, molecule: str = "DNA") -> dict:
    molecule = molecule.upper()
    seq = sequence.upper().replace(" ", "").replace("\n", "")
    alphabet = set("ACGTNRYKMSWBDHV") if molecule == "DNA" else set("ACGUNRYKMSWBDHV")
    if molecule not in {"DNA", "RNA"}:
        raise ValueError("Molecule must be DNA or RNA")
    invalid = sorted(set(seq) - alphabet)
    if invalid:
        raise ValueError("Invalid {} symbols: {}".format(molecule, ", ".join(invalid)))
    if molecule == "DNA":
        bioseq = Seq(seq)
        rna = str(bioseq.transcribe())
        complement = str(bioseq.complement())
        reverse_complement = str(bioseq.reverse_complement())
    else:
        bioseq = Seq(seq)
        rna = seq
        complement = str(bioseq.complement_rna())
        reverse_complement = str(bioseq.reverse_complement_rna())
    triplets = [seq[i : i + 3] for i in range(0, len(seq) - 2, 3)]
    return {
        "molecule": molecule,
        "length": len(seq),
        "counts": dict(Counter(seq)),
        "complement": complement,
        "reverse_complement": reverse_complement,
        "rna_transcript": rna,
        "frame_1_codons": dict(Counter(triplets)),
        "frame_1_codon_count": len(triplets),
    }


def translate(
    sequence: str,
    molecule: str = "DNA",
    frame: int = 1,
    table: int | str = 1,
    to_stop: bool = False,
) -> str:
    if frame not in {1, 2, 3}:
        raise ValueError("Forward reading frame must be 1, 2, or 3")
    seq = sequence.upper().replace(" ", "").replace("\n", "")
    molecule = molecule.upper()
    if molecule not in {"DNA", "RNA"}:
        raise ValueError("Translation input molecule must be DNA or RNA")
    valid = set("ACGTNRYKMSWBDHV") if molecule == "DNA" else set("ACGUNRYKMSWBDHV")
    invalid = sorted(set(seq) - valid)
    if invalid:
        raise ValueError("Invalid {} symbols: {}".format(molecule, ", ".join(invalid)))
    coding = Seq(seq[frame - 1 :])
    if molecule == "RNA":
        coding = coding.back_transcribe()
    coding = coding[: len(coding) - len(coding) % 3]
    return str(coding.translate(table=table, to_stop=to_stop))
