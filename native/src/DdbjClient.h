#pragma once

#include <QObject>
#include <QNetworkAccessManager>
#include <QNetworkRequest>
#include <QUrl>
#include <QString>
#include <QJsonObject>

class DdbjClient : public QObject
{
    Q_OBJECT

public:
    explicit DdbjClient(QObject *parent = nullptr);
    ~DdbjClient();

    // === DDBJ GETENTRY Web API ===

    Q_INVOKABLE void fetchByAccession(const QString &accession);
    Q_INVOKABLE void fetchFlatFile(const QString &accession);
    Q_INVOKABLE void fetchFasta(const QString &accession);
    Q_INVOKABLE void fetchXml(const QString &accession);

    // === Property accessors ===

    QNetworkAccessManager *networkManager() const { return m_networkManager; }

signals:
    void fetchCompleted(const QString &accession, const QString &data);
    void flatFileCompleted(const QString &accession, const QString &data);
    void fastaCompleted(const QString &accession, const QString &data);
    void xmlCompleted(const QString &accession, const QString &data);
    void fetchError(const QString &error);
    void downloadProgress(qint64 bytesReceived, qint64 bytesTotal);

private:
    void processDdbjFetch(class QNetworkReply *reply);
    void processDdbjFlatFileFetch(class QNetworkReply *reply);
    void processDdbjFastaFetch(class QNetworkReply *reply);
    void processDdbjXmlFetch(class QNetworkReply *reply);

    // Internal: extract organism from DDBJ response
    QString extractDdbjOrganism(const QString &responseText);

    QNetworkAccessManager *m_networkManager;
};
