#include "SequenceOps.h"

#include <QHash>
#include <algorithm>

namespace SequenceOps
{

namespace
{

// The standard genetic code, keyed by RNA codon (with U). Covers only the
// 4-letter ACGU alphabet; codons containing ambiguity codes translate to 'X'.
const QHash<QString, QChar> &codonTable()
{
    static const QHash<QString, QChar> table = {
        {"UUU", 'F'}, {"UUC", 'F'}, {"UUA", 'L'}, {"UUG", 'L'},
        {"CUU", 'L'}, {"CUC", 'L'}, {"CUA", 'L'}, {"CUG", 'L'},
        {"AUU", 'I'}, {"AUC", 'I'}, {"AUA", 'I'}, {"AUG", 'M'},
        {"GUU", 'V'}, {"GUC", 'V'}, {"GUA", 'V'}, {"GUG", 'V'},
        {"UCU", 'S'}, {"UCC", 'S'}, {"UCA", 'S'}, {"UCG", 'S'},
        {"CCU", 'P'}, {"CCC", 'P'}, {"CCA", 'P'}, {"CCG", 'P'},
        {"ACU", 'T'}, {"ACC", 'T'}, {"ACA", 'T'}, {"ACG", 'T'},
        {"GCU", 'A'}, {"GCC", 'A'}, {"GCA", 'A'}, {"GCG", 'A'},
        {"UAU", 'Y'}, {"UAC", 'Y'}, {"UAA", '*'}, {"UAG", '*'},
        {"CAU", 'H'}, {"CAC", 'H'}, {"CAA", 'Q'}, {"CAG", 'Q'},
        {"AAU", 'N'}, {"AAC", 'N'}, {"AAA", 'K'}, {"AAG", 'K'},
        {"GAU", 'D'}, {"GAC", 'D'}, {"GAA", 'E'}, {"GAG", 'E'},
        {"UGU", 'C'}, {"UGC", 'C'}, {"UGA", '*'}, {"UGG", 'W'},
        {"CGU", 'R'}, {"CGC", 'R'}, {"CGA", 'R'}, {"CGG", 'R'},
        {"AGU", 'S'}, {"AGC", 'S'}, {"AGA", 'R'}, {"AGG", 'R'},
        {"GGU", 'G'}, {"GGC", 'G'}, {"GGA", 'G'}, {"GGG", 'G'},
    };
    return table;
}

QChar complementBase(QChar c, bool isRna)
{
    switch (c.toUpper().unicode()) {
    case 'A': return isRna ? QChar('U') : QChar('T');
    case 'T': case 'U': return QChar('A');
    case 'C': return QChar('G');
    case 'G': return QChar('C');
    default: return c; // Ambiguity codes (N, R, Y, ...) pass through unchanged.
    }
}

} // namespace

QString transcribe(const QString &dna)
{
    QString rna = dna;
    for (QChar &c : rna) {
        if (c == QLatin1Char('T'))
            c = QLatin1Char('U');
        else if (c == QLatin1Char('t'))
            c = QLatin1Char('u');
    }
    return rna;
}

QString complement(const QString &sequence, bool isRna)
{
    QString result;
    result.reserve(sequence.size());
    for (QChar c : sequence)
        result.append(complementBase(c, isRna));
    return result;
}

QString reverseComplement(const QString &sequence, bool isRna)
{
    QString comp = complement(sequence, isRna);
    std::reverse(comp.begin(), comp.end());
    return comp;
}

QString translate(const QString &sequence, int frame)
{
    QString rna = transcribe(sequence).toUpper();
    const auto &table = codonTable();

    QString protein;
    for (int i = frame; i + 3 <= rna.size(); i += 3) {
        QString codon = rna.mid(i, 3);
        protein.append(table.value(codon, QChar('X')));
    }
    return protein;
}

QVector<OrfCandidate> findOrfs(const QString &dnaSequence, int minCodons)
{
    QVector<OrfCandidate> orfs;
    const qint64 len = dnaSequence.size();

    auto scanStrand = [&](const QString &seq, const QString &strand) {
        for (int frameOffset = 0; frameOffset < 3; ++frameOffset) {
            QString protein = translate(seq, frameOffset);
            int searchFrom = 0;
            while (true) {
                int startIdx = protein.indexOf(QLatin1Char('M'), searchFrom);
                if (startIdx < 0)
                    break;

                int stopIdx = protein.indexOf(QLatin1Char('*'), startIdx);
                if (stopIdx < 0)
                    break;

                int codonCount = stopIdx - startIdx + 1;
                if (codonCount >= minCodons) {
                    OrfCandidate orf;
                    orf.strand = strand;
                    orf.proteinSequence = protein.mid(startIdx, stopIdx - startIdx);

                    // Codon index -> nucleotide index within this strand's sequence.
                    qint64 ntStart = frameOffset + static_cast<qint64>(startIdx) * 3;
                    qint64 ntEnd = frameOffset + static_cast<qint64>(stopIdx) * 3 + 2;

                    if (strand == QLatin1String("+")) {
                        orf.frame = frameOffset + 1;
                        orf.start = ntStart + 1;       // one-based inclusive
                        orf.end = ntEnd + 1;
                    } else {
                        orf.frame = -(frameOffset + 1);
                        // Map reverse-strand coordinates back onto the original sequence.
                        orf.start = len - ntEnd;
                        orf.end = len - ntStart;
                    }

                    orfs.append(orf);
                }

                searchFrom = startIdx + 1;
            }
        }
    };

    scanStrand(dnaSequence, QStringLiteral("+"));
    scanStrand(reverseComplement(dnaSequence), QStringLiteral("-"));

    return orfs;
}

NucleotideSummary summarizeNucleotide(const QString &sequence)
{
    NucleotideSummary summary;
    summary.length = sequence.size();

    for (QChar c : sequence) {
        switch (c.toUpper().unicode()) {
        case 'A': ++summary.countA; break;
        case 'C': ++summary.countC; break;
        case 'G': ++summary.countG; break;
        case 'T': case 'U': ++summary.countT; break;
        default: ++summary.countOther; break;
        }
    }

    if (summary.length > 0) {
        summary.gcContent = static_cast<double>(summary.countG + summary.countC)
            / static_cast<double>(summary.length);
    }

    return summary;
}

ProteinSummary summarizeProtein(const QString &sequence)
{
    ProteinSummary summary;
    summary.length = sequence.size();
    summary.countStopCodons = sequence.count(QLatin1Char('*'));
    return summary;
}

FastqQualitySummary summarizeFastqQuality(const QVector<FastqRecord> &records)
{
    FastqQualitySummary summary;
    summary.readCount = records.size();

    qint64 total = 0;
    qint64 sum = 0;
    bool first = true;

    for (const FastqRecord &record : records) {
        for (QChar c : record.qualities) {
            // Phred+33 encoding.
            int q = c.unicode() - 33;
            sum += q;
            ++total;
            if (first) {
                summary.minQuality = summary.maxQuality = q;
                first = false;
            } else {
                summary.minQuality = std::min(summary.minQuality, q);
                summary.maxQuality = std::max(summary.maxQuality, q);
            }
        }
    }

    if (total > 0)
        summary.meanQuality = static_cast<double>(sum) / static_cast<double>(total);

    return summary;
}

} // namespace SequenceOps
