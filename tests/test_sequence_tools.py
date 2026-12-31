from biolab_studio.bioinformatics.analysis import find_orfs, motif_hits, pairwise_alignment
from biolab_studio.bioinformatics.molecular import nucleotide_analysis, translate
from biolab_studio.bioinformatics.sequences import SequenceRecord, nucleotide_stats


def test_nucleotide_statistics_excludes_ambiguous_from_gc_denominator():
    result = nucleotide_stats("ACGTNN")
    assert result["length"] == 6
    assert result["gc_percent"] == 50
    assert result["ambiguous_count"] == 2


def test_orf_coordinates_are_one_based_inclusive_and_stop_excluded_from_peptide():
    result = find_orfs("CCCATGAAATAACCC", minimum_aa=2)
    plus = next(orf for orf in result if orf.strand == "+")
    assert (plus.start, plus.end, plus.frame) == (4, 12, 1)
    assert plus.protein == "MK"
    assert plus.nucleotide_length == 6


def test_exact_motif_search_overlapping_and_reverse_complement():
    hits = motif_hits("AGCTAG", "AG", reverse_complement=True)
    assert [(h["start"], h["strand"]) for h in hits] == [(1, "+"), (3, "-"), (5, "+")]


def test_alignment_identity_includes_gap_columns():
    result = pairwise_alignment("ACGT", "ACCT")
    assert result["alignment_length"] == 4
    assert result["matches"] == 3
    assert result["mismatches"] == 1
    assert result["identity_percent"] == 75
    assert "including gap columns" in result["identity_definition"]


def test_sequence_record_quality_is_optional():
    assert SequenceRecord("r1", "", "ACGT", "DNA").qualities is None


def test_dna_transcription_and_translation():
    result = nucleotide_analysis("ATGAAATAG", "DNA")
    assert result["rna_transcript"] == "AUGAAAUAG"
    assert translate("ATGAAATAG", to_stop=True) == "MK"


def test_translation_validates_frame():
    try:
        translate("ATG", frame=4)
    except ValueError as exc:
        assert "frame" in str(exc)
    else:
        raise AssertionError("invalid frame was accepted")
