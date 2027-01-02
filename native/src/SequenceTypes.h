#pragma once

#include <QString>
#include <QVector>

// A single sequence record from FASTA, GenBank, or EMBL input.
struct SequenceRecord
{
    QString id;
    QString description;
    QString sequence;       // Always uppercase, whitespace stripped.
    QString moleculeType;   // "DNA", "RNA", "protein", or empty if unknown.
};

// A single FASTQ record with per-base Phred quality string (same length as sequence).
struct FastqRecord
{
    QString id;
    QString sequence;
    QString qualities;
};

// A start-to-stop open reading frame candidate.
// start/end are one-based inclusive coordinates into the input sequence
// (not the translated frame), matching the existing project's convention.
struct OrfCandidate
{
    int frame = 0;          // 1, 2, 3 (forward) or -1, -2, -3 (reverse strand).
    qint64 start = 0;
    qint64 end = 0;
    QString strand;         // "+" or "-"
    QString proteinSequence;
};

struct AlignmentResult
{
    QString alignedA;
    QString alignedB;
    int score = 0;
    double identity = 0.0;  // Fraction of aligned, non-gap columns that match, in [0, 1].
};

struct NucleotideSummary
{
    qint64 length = 0;
    double gcContent = 0.0; // Fraction in [0, 1].
    qint64 countA = 0;
    qint64 countC = 0;
    qint64 countG = 0;
    qint64 countT = 0;
    qint64 countOther = 0;
};

struct ProteinSummary
{
    qint64 length = 0;
    qint64 countStopCodons = 0; // Count of '*' characters in the sequence.
};

struct FastqQualitySummary
{
    qint64 readCount = 0;
    double meanQuality = 0.0;
    int minQuality = 0;
    int maxQuality = 0;
};
