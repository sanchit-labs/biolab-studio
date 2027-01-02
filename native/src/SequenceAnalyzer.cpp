#include "SequenceAnalyzer.h"

#include "SequenceFormats.h"
#include "SequenceOps.h"
#include "SequenceAlignment.h"

#include <QFile>
#include <QFileInfo>
#include <QJsonArray>

namespace
{

constexpr qint64 kMaxSequenceFileBytes = 20 * 1024 * 1024;

QJsonObject recordToJson(const SequenceRecord &record)
{
    QJsonObject obj;
    obj["id"] = record.id;
    obj["description"] = record.description;
    obj["sequence"] = record.sequence;
    obj["moleculeType"] = record.moleculeType;
    obj["length"] = record.sequence.length();
    return obj;
}

QJsonObject fastqRecordToJson(const FastqRecord &record)
{
    QJsonObject obj;
    obj["id"] = record.id;
    obj["sequence"] = record.sequence;
    obj["qualities"] = record.qualities;
    obj["length"] = record.sequence.length();
    return obj;
}

QJsonObject nucleotideSummaryToJson(const NucleotideSummary &s)
{
    QJsonObject obj;
    obj["length"] = s.length;
    obj["gcContent"] = s.gcContent;
    obj["countA"] = s.countA;
    obj["countC"] = s.countC;
    obj["countG"] = s.countG;
    obj["countT"] = s.countT;
    obj["countOther"] = s.countOther;
    return obj;
}

QJsonObject proteinSummaryToJson(const ProteinSummary &s)
{
    QJsonObject obj;
    obj["length"] = s.length;
    obj["countStopCodons"] = s.countStopCodons;
    return obj;
}

QJsonObject fastqQualitySummaryToJson(const FastqQualitySummary &s)
{
    QJsonObject obj;
    obj["readCount"] = s.readCount;
    obj["meanQuality"] = s.meanQuality;
    obj["minQuality"] = s.minQuality;
    obj["maxQuality"] = s.maxQuality;
    return obj;
}

QJsonObject orfToJson(const OrfCandidate &orf)
{
    QJsonObject obj;
    obj["frame"] = orf.frame;
    obj["strand"] = orf.strand;
    obj["start"] = orf.start;
    obj["end"] = orf.end;
    obj["proteinSequence"] = orf.proteinSequence;
    return obj;
}

QJsonObject alignmentToJson(const AlignmentResult &result)
{
    QJsonObject obj;
    obj["alignedA"] = result.alignedA;
    obj["alignedB"] = result.alignedB;
    obj["score"] = result.score;
    obj["identity"] = result.identity;
    return obj;
}

} // namespace

SequenceAnalyzer::SequenceAnalyzer(QObject *parent)
    : QObject(parent)
{
}

QJsonObject SequenceAnalyzer::readSequenceFile(const QUrl &url) const
{
    const QFileInfo info(url.toLocalFile());
    QFile file(info.filePath());
    if (!file.open(QIODevice::ReadOnly))
        return {{"error", QStringLiteral("Cannot read %1: %2").arg(info.fileName(), file.errorString())}};

    // Everything is held in memory and shown in the editor, so very large
    // read sets are refused instead of exhausting an 8 GB machine.
    const QString tooLarge = QStringLiteral("%1 is larger than 20 MB, which is more than this "
                                            "workspace can show at once.").arg(info.fileName());
    if (info.size() > kMaxSequenceFileBytes)
        return {{"error", tooLarge}};

    QByteArray data = file.readAll();
    if (SequenceFormats::isGzipData(data)) {
        bool ok = false;
        data = SequenceFormats::gunzip(data, &ok);
        if (!ok)
            return {{"error", QStringLiteral("%1 is not a valid gzip file.").arg(info.fileName())}};
        if (data.size() > kMaxSequenceFileBytes)
            return {{"error", tooLarge}};
    }
    return {{"text", QString::fromUtf8(data)}, {"fileName", info.fileName()}};
}

void SequenceAnalyzer::parseFasta(const QString &text)
{
    if (text.trimmed().isEmpty()) {
        emit fastaParsed(QJsonObject(), QStringLiteral("No input provided."));
        return;
    }

    QVector<SequenceRecord> records = SequenceFormats::parseFasta(text);
    QJsonArray array;
    for (const SequenceRecord &record : records)
        array.append(recordToJson(record));

    QJsonObject result;
    result["records"] = array;
    result["count"] = array.size();
    emit fastaParsed(result, QString());
}

void SequenceAnalyzer::parseFastq(const QString &text)
{
    if (text.trimmed().isEmpty()) {
        emit fastqParsed(QJsonObject(), QStringLiteral("No input provided."));
        return;
    }

    QVector<FastqRecord> records = SequenceFormats::parseFastq(text);
    QJsonArray array;
    for (const FastqRecord &record : records)
        array.append(fastqRecordToJson(record));

    QJsonObject result;
    result["records"] = array;
    result["count"] = array.size();
    result["qualitySummary"] = fastqQualitySummaryToJson(SequenceOps::summarizeFastqQuality(records));
    emit fastqParsed(result, QString());
}

void SequenceAnalyzer::parseGenBank(const QString &text)
{
    if (text.trimmed().isEmpty()) {
        emit genBankParsed(QJsonObject(), QStringLiteral("No input provided."));
        return;
    }

    QVector<SequenceRecord> records = SequenceFormats::parseGenBank(text);
    QJsonArray array;
    for (const SequenceRecord &record : records)
        array.append(recordToJson(record));

    QJsonObject result;
    result["records"] = array;
    result["count"] = array.size();
    emit genBankParsed(result, QString());
}

void SequenceAnalyzer::parseEmbl(const QString &text)
{
    if (text.trimmed().isEmpty()) {
        emit emblParsed(QJsonObject(), QStringLiteral("No input provided."));
        return;
    }

    QVector<SequenceRecord> records = SequenceFormats::parseEmbl(text);
    QJsonArray array;
    for (const SequenceRecord &record : records)
        array.append(recordToJson(record));

    QJsonObject result;
    result["records"] = array;
    result["count"] = array.size();
    emit emblParsed(result, QString());
}

void SequenceAnalyzer::summarizeNucleotide(const QString &sequence)
{
    if (sequence.trimmed().isEmpty()) {
        emit nucleotideSummarized(QJsonObject(), QStringLiteral("No sequence provided."));
        return;
    }
    emit nucleotideSummarized(nucleotideSummaryToJson(SequenceOps::summarizeNucleotide(sequence)), QString());
}

void SequenceAnalyzer::summarizeProtein(const QString &sequence)
{
    if (sequence.trimmed().isEmpty()) {
        emit proteinSummarized(QJsonObject(), QStringLiteral("No sequence provided."));
        return;
    }
    emit proteinSummarized(proteinSummaryToJson(SequenceOps::summarizeProtein(sequence)), QString());
}

QString SequenceAnalyzer::transcribe(const QString &dna)
{
    return SequenceOps::transcribe(dna);
}

QString SequenceAnalyzer::complement(const QString &sequence, bool isRna)
{
    return SequenceOps::complement(sequence, isRna);
}

QString SequenceAnalyzer::reverseComplement(const QString &sequence, bool isRna)
{
    return SequenceOps::reverseComplement(sequence, isRna);
}

QString SequenceAnalyzer::translate(const QString &sequence, int frame)
{
    return SequenceOps::translate(sequence, frame);
}

void SequenceAnalyzer::findOrfs(const QString &sequence, int minCodons)
{
    if (sequence.trimmed().isEmpty()) {
        emit orfsFound(QJsonObject(), QStringLiteral("No sequence provided."));
        return;
    }

    QVector<OrfCandidate> orfs = SequenceOps::findOrfs(sequence, minCodons);
    QJsonArray array;
    for (const OrfCandidate &orf : orfs)
        array.append(orfToJson(orf));

    QJsonObject result;
    result["orfs"] = array;
    result["count"] = array.size();
    emit orfsFound(result, QString());
}

void SequenceAnalyzer::alignGlobal(const QString &a, const QString &b)
{
    if (a.trimmed().isEmpty() || b.trimmed().isEmpty()) {
        emit globalAlignmentCompleted(QJsonObject(), QStringLiteral("Both sequences are required."));
        return;
    }
    emit globalAlignmentCompleted(alignmentToJson(SequenceAlignment::globalAlign(a, b)), QString());
}

void SequenceAnalyzer::alignLocal(const QString &a, const QString &b)
{
    if (a.trimmed().isEmpty() || b.trimmed().isEmpty()) {
        emit localAlignmentCompleted(QJsonObject(), QStringLiteral("Both sequences are required."));
        return;
    }
    emit localAlignmentCompleted(alignmentToJson(SequenceAlignment::localAlign(a, b)), QString());
}

void SequenceAnalyzer::findMotif(const QString &sequence, const QString &motif)
{
    if (sequence.trimmed().isEmpty() || motif.trimmed().isEmpty()) {
        emit motifFound(QJsonObject(), QStringLiteral("Both a sequence and a motif are required."));
        return;
    }

    QVector<qint64> positions = SequenceAlignment::findMotifPositions(sequence, motif);
    QJsonArray array;
    for (qint64 pos : positions)
        array.append(pos);

    QJsonObject result;
    result["positions"] = array;
    result["count"] = array.size();
    emit motifFound(result, QString());
}
