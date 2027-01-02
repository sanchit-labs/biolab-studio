#pragma once

#include "SequenceTypes.h"

#include <QByteArray>
#include <QString>
#include <QVector>

namespace SequenceFormats
{

// True if data starts with the gzip magic bytes (0x1f 0x8b).
bool isGzipData(const QByteArray &data);

// Decompresses real gzip-format data (not Qt's qCompress/qUncompress format).
// Returns an empty array and sets *ok = false on malformed input.
QByteArray gunzip(const QByteArray &data, bool *ok = nullptr);

// Parses FASTA-format text into records. Sequence lines are concatenated,
// whitespace-stripped, and uppercased. Empty input yields an empty vector.
QVector<SequenceRecord> parseFasta(const QString &text);

// Parses FASTQ-format text (4 lines per record: @id, sequence, +, qualities).
// Records with a sequence/quality length mismatch are skipped.
QVector<FastqRecord> parseFastq(const QString &text);

// Parses a minimal GenBank flat-file: LOCUS name, DEFINITION text, and the
// ORIGIN sequence block. Supports multiple concatenated "//"-terminated records.
QVector<SequenceRecord> parseGenBank(const QString &text);

// Parses a minimal EMBL flat-file: ID line, DE description lines, and the
// SQ sequence block. Supports multiple concatenated "//"-terminated records.
QVector<SequenceRecord> parseEmbl(const QString &text);

} // namespace SequenceFormats
