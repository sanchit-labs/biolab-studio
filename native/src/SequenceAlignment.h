#pragma once

#include "SequenceTypes.h"

#include <QString>
#include <QVector>

namespace SequenceAlignment
{

// Needleman-Wunsch global alignment. Positive match, negative mismatch/gap
// scores are expected but not required.
AlignmentResult globalAlign(const QString &a, const QString &b,
                             int matchScore = 1, int mismatchScore = -1, int gapPenalty = -2);

// Smith-Waterman local alignment. alignedA/alignedB contain only the
// best-scoring local subsequence, not the full inputs.
AlignmentResult localAlign(const QString &a, const QString &b,
                            int matchScore = 1, int mismatchScore = -1, int gapPenalty = -2);

// Finds every exact, overlapping occurrence of motif within sequence.
// Returns one-based start positions (case-insensitive).
QVector<qint64> findMotifPositions(const QString &sequence, const QString &motif);

// Given a set of already-aligned sequences of equal length (an MSA), returns
// the fraction of non-gap characters in each column that agree with that
// column's most common character. Gap-only columns score 0.
QVector<double> columnConservation(const QVector<QString> &alignedSequences);

} // namespace SequenceAlignment
