#pragma once

#include <QObject>
#include <QJsonObject>
#include <QString>
#include <QUrl>

// QObject service wrapper around the Phase 4 scientific-parity engine
// (SequenceFormats, SequenceOps, SequenceAlignment). All work here is local
// CPU computation, so every invokable completes synchronously and emits its
// result signal before returning — there is no async/loading state to track,
// unlike the network-backed provider clients (DatabaseExplorer, LiteratureSearch).
class SequenceAnalyzer : public QObject
{
    Q_OBJECT

public:
    explicit SequenceAnalyzer(QObject *parent = nullptr);

    // === Files ===
    // Reads a local sequence file, decompressing gzip data. Returns
    // {text, fileName} on success or {error}.
    Q_INVOKABLE QJsonObject readSequenceFile(const QUrl &url) const;

    // === Parsing ===
    // `text` may be gzip-compressed-then-base64-encoded for QML convenience
    // (QML has no raw-bytes type); plain text is also accepted as-is.
    Q_INVOKABLE void parseFasta(const QString &text);
    Q_INVOKABLE void parseFastq(const QString &text);
    Q_INVOKABLE void parseGenBank(const QString &text);
    Q_INVOKABLE void parseEmbl(const QString &text);

    // === Summaries ===
    Q_INVOKABLE void summarizeNucleotide(const QString &sequence);
    Q_INVOKABLE void summarizeProtein(const QString &sequence);

    // === Transforms ===
    Q_INVOKABLE QString transcribe(const QString &dna);
    Q_INVOKABLE QString complement(const QString &sequence, bool isRna = false);
    Q_INVOKABLE QString reverseComplement(const QString &sequence, bool isRna = false);
    Q_INVOKABLE QString translate(const QString &sequence, int frame = 0);

    // === Analysis ===
    Q_INVOKABLE void findOrfs(const QString &sequence, int minCodons = 1);
    Q_INVOKABLE void alignGlobal(const QString &a, const QString &b);
    Q_INVOKABLE void alignLocal(const QString &a, const QString &b);
    Q_INVOKABLE void findMotif(const QString &sequence, const QString &motif);

signals:
    void fastaParsed(const QJsonObject &result, const QString &error);
    void fastqParsed(const QJsonObject &result, const QString &error);
    void genBankParsed(const QJsonObject &result, const QString &error);
    void emblParsed(const QJsonObject &result, const QString &error);

    void nucleotideSummarized(const QJsonObject &summary, const QString &error);
    void proteinSummarized(const QJsonObject &summary, const QString &error);

    void orfsFound(const QJsonObject &result, const QString &error);
    void globalAlignmentCompleted(const QJsonObject &result, const QString &error);
    void localAlignmentCompleted(const QJsonObject &result, const QString &error);
    void motifFound(const QJsonObject &result, const QString &error);
};
