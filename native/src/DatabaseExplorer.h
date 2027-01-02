#pragma once

#include <QObject>
#include <QNetworkAccessManager>
#include <QNetworkRequest>
#include <QUrl>
#include <QString>
#include <QJsonObject>

class DatabaseExplorer : public QObject
{
    Q_OBJECT

public:
    explicit DatabaseExplorer(QObject *parent = nullptr);
    ~DatabaseExplorer();

    // === NCBI Nucleotide Search ===

    Q_INVOKABLE void searchNucleotide(const QString &term);
    Q_INVOKABLE void searchProtein(const QString &term);
    Q_INVOKABLE void searchGene(const QString &term);

    // === NCBI EFetch — retrieve full records ===

    Q_INVOKABLE void fetchNucleotide(const QString &accession, const QString &db = QString());
    Q_INVOKABLE void fetchProteinRecord(const QString &accession, const QString &db = QString());

    // === NCBI ESummary — metadata ===

    Q_INVOKABLE void summarizeNucleotide(const QString &accession, const QString &db = QString());
    Q_INVOKABLE void summarizeProtein(const QString &accession, const QString &db = QString());

signals:
    // Search results
    void nucleotideSearchCompleted(const QJsonObject &results, const QString &error);
    void proteinSearchCompleted(const QJsonObject &results, const QString &error);
    void geneSearchCompleted(const QJsonObject &results, const QString &error);

    // EFetch results
    void nucleotideFetchCompleted(const QString &fasta, const QString &error);
    void proteinFetchCompleted(const QString &genpept, const QString &error);

    // ESummary results
    void nucleotideSummaryCompleted(const QJsonObject &summary, const QString &error);
    void proteinSummaryCompleted(const QJsonObject &summary, const QString &error);

private:
    void processNucleotideSearch(class QNetworkReply *reply);
    void processProteinSearch(class QNetworkReply *reply);
    void processGeneSearch(class QNetworkReply *reply);
    void processNucleotideFetch(class QNetworkReply *reply);
    void processProteinFetch(class QNetworkReply *reply);
    void processNucleotideSummary(class QNetworkReply *reply);
    void processProteinSummary(class QNetworkReply *reply);

    QJsonObject parseESearch(const QString &jsonText);
    QString extractSequenceFromFasta(const QString &fastaText);
    QJsonObject parseNucleotideSummary(const QString &jsonText);
    QJsonObject parseProteinSummary(const QString &jsonText);

    QNetworkAccessManager *m_networkManager;
};