#include "EnaClient.h"

#include <QNetworkAccessManager>
#include <QNetworkRequest>
#include <QNetworkReply>
#include <QUrlQuery>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QDebug>
#include <QDateTime>
#include <QCoreApplication>
#include <QRegularExpression>

EnaClient::EnaClient(QObject *parent)
    : QObject(parent)
    , m_networkManager(new QNetworkAccessManager(this))
{
}

EnaClient::~EnaClient()
{
}

// ============================================================
// ENA Browser API — Search
// ============================================================

// Fields available for both "sequence" and "read_run" results.
static const char *const kEnaFields =
    "accession,description,scientific_name,first_public,last_updated,base_count";

void EnaClient::searchByText(const QString &query, const QString &resultType)
{
    // Plain words search the record description. Text that already looks like a
    // portal query (field="value", tax_eq(9606)) is passed through unchanged.
    QString enaQuery = query.trimmed();
    if (!enaQuery.contains(QLatin1Char('=')) && !enaQuery.contains(QLatin1Char('('))) {
        enaQuery.remove(QLatin1Char('"'));
        enaQuery = QStringLiteral("description=\"*%1*\"").arg(enaQuery);
    }

    QString baseUrl = "https://www.ebi.ac.uk/ena/portal/api/search";
    QUrlQuery urlQuery;
    urlQuery.addQueryItem("query", enaQuery);
    urlQuery.addQueryItem("result", resultType.isEmpty() ? QStringLiteral("sequence") : resultType);
    urlQuery.addQueryItem("fields", kEnaFields);
    urlQuery.addQueryItem("limit", "20");
    urlQuery.addQueryItem("format", "json");

    QUrl url(baseUrl);
    url.setQuery(urlQuery);

    QNetworkRequest request(url);
    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processEnaSearch(reply);
        reply->deleteLater();
    });
}

void EnaClient::searchByAccession(const QString &accession)
{
    QString baseUrl = "https://www.ebi.ac.uk/ena/portal/api/search";
    // Run accessions (ERR/SRR/DRR) live in a separate result set from sequences,
    // and sequence accessions are indexed without their version suffix.
    static const QRegularExpression runPattern(
        QStringLiteral("^[ESD]RR\\d+$"), QRegularExpression::CaseInsensitiveOption);
    const QString id = accession.trimmed().section(QLatin1Char('.'), 0, 0).toUpper();
    const bool isRun = runPattern.match(id).hasMatch();

    QUrlQuery urlQuery;
    urlQuery.addQueryItem("query", QStringLiteral("accession=\"%1\"").arg(id));
    urlQuery.addQueryItem("result", isRun ? "read_run" : "sequence");
    urlQuery.addQueryItem("fields", kEnaFields);
    urlQuery.addQueryItem("format", "json");

    QUrl url(baseUrl);
    url.setQuery(urlQuery);

    QNetworkRequest request(url);
    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processEnaAccessionSearch(reply);
        reply->deleteLater();
    });
}

// ============================================================
// ENA Browser API — EFetch (retrieval)
// ============================================================

void EnaClient::fetchFasta(const QString &accession)
{
    QString urlString = QString("https://www.ebi.ac.uk/ena/browser/api/fasta/%1").arg(accession);
    QUrl url(urlString);
    QNetworkRequest request(url);

    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::downloadProgress, this, [this](qint64 bytesReceived, qint64 bytesTotal) {
        emit downloadProgress(bytesReceived, bytesTotal);
    });

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processEnaFastaFetch(reply);
        reply->deleteLater();
    });
}

void EnaClient::fetchEmbl(const QString &accession)
{
    QString urlString = QString("https://www.ebi.ac.uk/ena/browser/api/embl/%1").arg(accession);
    QUrl url(urlString);
    QNetworkRequest request(url);

    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processEnaEmblFetch(reply);
        reply->deleteLater();
    });
}

void EnaClient::fetchXml(const QString &accession)
{
    QString urlString = QString("https://www.ebi.ac.uk/ena/browser/api/xml/%1").arg(accession);
    QUrl url(urlString);
    QNetworkRequest request(url);

    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processEnaXmlFetch(reply);
        reply->deleteLater();
    });
}

// ============================================================
// Internal: Parse ENA search JSON response
// ============================================================

QJsonObject EnaClient::parseEnaSearchResponse(const QString &jsonText)
{
    QJsonDocument doc = QJsonDocument::fromJson(jsonText.toUtf8());
    if (doc.isArray()) {
        QJsonObject wrapper;
        wrapper.insert("results", doc.array());
        return wrapper;
    }
    if (doc.isObject()) {
        return doc.object();
    }
    return QJsonObject();
}

// ============================================================
// Internal: Parse ENA flatfile FASTA response
// ============================================================

QString EnaClient::extractSequenceFromEnaFasta(const QString &fastaText)
{
    QStringList lines = fastaText.split('\n', Qt::SkipEmptyParts);
    if (lines.isEmpty()) return {};

    QString sequence;
    for (int i = 0; i < lines.size(); ++i) {
        const QString &line = lines[i];
        if (line.startsWith('>')) {
            continue;
        }
        sequence += line;
    }

    sequence.remove(QRegularExpression(QStringLiteral("\\s")));
    return sequence;
}

// ============================================================
// Reply handlers — parse the response and emit the result
// ============================================================

void EnaClient::processEnaSearch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit searchCompleted(parseEnaSearchResponse(QString::fromUtf8(reply->readAll())), QString());
    } else {
        emit searchCompleted(QJsonObject(), reply->errorString());
        emit fetchError(reply->errorString());
    }
}

void EnaClient::processEnaAccessionSearch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit accessionSearchCompleted(parseEnaSearchResponse(QString::fromUtf8(reply->readAll())), QString());
    } else {
        emit accessionSearchCompleted(QJsonObject(), reply->errorString());
        emit fetchError(reply->errorString());
    }
}

void EnaClient::processEnaFastaFetch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit fastaRetrieved(QString::fromUtf8(reply->readAll()), QString());
    } else {
        emit fastaRetrieved(QString(), reply->errorString());
        emit fetchError(reply->errorString());
    }
}

void EnaClient::processEnaEmblFetch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit emblRetrieved(QString::fromUtf8(reply->readAll()), QString());
    } else {
        emit emblRetrieved(QString(), reply->errorString());
        emit fetchError(reply->errorString());
    }
}

void EnaClient::processEnaXmlFetch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit xmlRetrieved(QString::fromUtf8(reply->readAll()), QString());
    } else {
        emit xmlRetrieved(QString(), reply->errorString());
        emit fetchError(reply->errorString());
    }
}
