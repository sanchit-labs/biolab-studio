#pragma once

#include "SequenceTypes.h"

#include <QString>
#include <QVector>

namespace SequenceOps
{

// DNA -> RNA: replaces T/t with U/u. Leaves other characters untouched.
QString transcribe(const QString &dna);

// Base-pair complement of a DNA (or RNA, if isRna) sequence. Non-ACGTU
// characters (e.g. N, ambiguity codes) pass through unchanged.
QString complement(const QString &sequence, bool isRna = false);

QString reverseComplement(const QString &sequence, bool isRna = false);

// Translates a nucleotide sequence (DNA or RNA) to a protein sequence using
// the standard genetic code, starting at zero-based offset `frame` (0, 1, or 2).
// Stop codons are emitted as '*'. Trailing bases that don't form a full codon
// are dropped.
QString translate(const QString &sequence, int frame = 0);

// Finds all six-frame (3 forward, 3 reverse-complement) start (ATG) to stop
// codon open reading frame candidates at least minCodons long (including the
// start and stop codons). Coordinates are one-based inclusive positions into
// the original input sequence.
QVector<OrfCandidate> findOrfs(const QString &dnaSequence, int minCodons = 1);

NucleotideSummary summarizeNucleotide(const QString &sequence);

ProteinSummary summarizeProtein(const QString &sequence);

FastqQualitySummary summarizeFastqQuality(const QVector<FastqRecord> &records);

} // namespace SequenceOps
