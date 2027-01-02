#pragma once

#include <QObject>
#include <QNetworkAccessManager>
#include <QNetworkRequest>
#include <QUrl>
#include <QString>
#include <QJsonObject>

class EnaClient : public QObject
{
    Q_OBJECT

public:
    explicit EnaClient(QObject *parent = nullptr);
    ~EnaClient();

    // === ENA Browser API — Search ===

    Q_INVOKABLE void searchByText(const QString &query, const QString &resultType = QString());
    Q_INVOKABLE void searchByAccession(const QString &accession);

    // === ENA Browser API — EFetch (retrieval) ===

    Q_INVOKABLE void fetchFasta(const QString &accession);
    Q_INVOKABLE void fetchEmbl(const QString &accession);
    Q_INVOKABLE void fetchXml(const QString &accession);

    // === Property accessors ===

    QNetworkAccessManager *networkManager() const { return m_networkManager; }

signals:
    void searchCompleted(const QJsonObject &results, const QString &error);
    void accessionSearchCompleted(const QJsonObject &results, const QString &error);
    void fastaRetrieved(const QString &fasta, const QString &error);
    void emblRetrieved(const QString &embl, const QString &error);
    void xmlRetrieved(const QString &xml, const QString &error);
    void fetchError(const QString &error);
    void downloadProgress(qint64 bytesReceived, qint64 bytesTotal);

private:
    void processEnaSearch(class QNetworkReply *reply);
    void processEnaAccessionSearch(class QNetworkReply *reply);
    void processEnaFastaFetch(class QNetworkReply *reply);
    void processEnaEmblFetch(class QNetworkReply *reply);
    void processEnaXmlFetch(class QNetworkReply *reply);

    // Internal: parse ENA search JSON
    QJsonObject parseEnaSearchResponse(const QString &jsonText);

    // Internal: extract sequence from ENA FASTA response
    QString extractSequenceFromEnaFasta(const QString &fastaText);

    QNetworkAccessManager *m_networkManager;
};
