#pragma once

#include <QObject>
#include <QNetworkAccessManager>
#include <QNetworkRequest>
#include <QUrl>
#include <QString>
#include <QJsonObject>

class UniProtClient : public QObject
{
    Q_OBJECT

public:
    explicit UniProtClient(QObject *parent = nullptr);
    ~UniProtClient();

    // === UniProt REST API ===
    // Search by free-text keyword (e.g., "kinase human")
    Q_INVOKABLE void searchByKeyword(const QString &keyword);

    // Retrieve a protein entry by its UniProt accession (e.g., P04637)
    Q_INVOKABLE void searchByAccession(const QString &accession);

    // Search by gene name (optionally limit to organism)
    Q_INVOKABLE void searchByGene(const QString &geneName, const QString &organism = QString());

signals:
    void searchCompleted(const QJsonObject &results, const QString &error);
    void entryRetrieved(const QString &accession, const QString &data, const QString &error);
    void fetchError(const QString &error);

private:
    void processUniProtSearch(class QNetworkReply *reply);
    void processUniProtEntry(class QNetworkReply *reply);

    // Helpers for parsing UniProt JSON responses
    QJsonObject parseUniProtSearch(const QString &jsonText);
    QString extractUniProtAccession(const QString &jsonText);
    QString extractUniProtProteinName(const QString &jsonText);
    QString extractUniProtOrganism(const QString &jsonText);
    QString extractUniProtSequenceLength(const QString &jsonText);
    QString extractUniProtGeneNames(const QString &jsonText);

    QNetworkAccessManager *m_networkManager;
};