#include "DdbjClient.h"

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

DdbjClient::DdbjClient(QObject *parent)
    : QObject(parent)
    , m_networkManager(new QNetworkAccessManager(this))
{
}

DdbjClient::~DdbjClient()
{
}

// ============================================================
// DDBJ GETENTRY Web API — Accession-based record retrieval
// ============================================================

static QUrl getentryUrl(const QString &accession, const char *format)
{
    return QUrl(QStringLiteral("https://getentry.ddbj.nig.ac.jp/getentry/na/%1?format=%2&filetype=text")
                    .arg(accession.trimmed(), QLatin1String(format)));
}

void DdbjClient::fetchByAccession(const QString &accession)
{
    // DDBJ getentry API: https://www.ddbj.nig.ac.jp/services/getentry-e.html
    const QUrl url = getentryUrl(accession, "flatfile");
    QNetworkRequest request(url);

    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply, accession]() {
        processDdbjFetch(reply);
        Q_UNUSED(accession);
        reply->deleteLater();
    });
}

// ============================================================
// Alternative: Direct flat-file retrieval
// ============================================================

void DdbjClient::fetchFlatFile(const QString &accession)
{
    // DDBJ flat-file via the get-entry endpoint
    const QUrl url = getentryUrl(accession, "flatfile");
    QNetworkRequest request(url);

    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processDdbjFlatFileFetch(reply);
        reply->deleteLater();
    });
}

// ============================================================
// FASTA retrieval
// ============================================================

void DdbjClient::fetchFasta(const QString &accession)
{
    // DDBJ provides FASTA through the getentry API
    const QUrl url = getentryUrl(accession, "fasta");
    QNetworkRequest request(url);

    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::downloadProgress, this, [this](qint64 bytesReceived, qint64 bytesTotal) {
        emit downloadProgress(bytesReceived, bytesTotal);
    });

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processDdbjFastaFetch(reply);
        reply->deleteLater();
    });
}

// ============================================================
// XML retrieval
// ============================================================

void DdbjClient::fetchXml(const QString &accession)
{
    // DDBJ XML via getentry
    const QUrl url = getentryUrl(accession, "xml");
    QNetworkRequest request(url);

    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processDdbjXmlFetch(reply);
        reply->deleteLater();
    });
}

// ============================================================
// Internal: Parse DDBJ JSON/flat response
// ============================================================

QString DdbjClient::extractDdbjOrganism(const QString &responseText)
{
    // DDBJ flat-file organism line typically: ORGANISM  Homo sapiens
    // or in JSON: organism name field
    QString result;

    QStringList lines = responseText.split('\n', Qt::SkipEmptyParts);
    for (const QString &line : lines) {
        if (line.contains(QLatin1String("ORGANISM"), Qt::CaseInsensitive)) {
            int idx = line.indexOf(QLatin1Char(' '));
            if (idx > 0) {
                result = line.mid(idx + 1).trimmed();
                break;
            }
        }
        if (line.contains(QLatin1String("\"organism\""), Qt::CaseInsensitive)) {
            QJsonDocument doc = QJsonDocument::fromJson(responseText.toUtf8());
            if (doc.isObject()) {
                QJsonObject obj = doc.object();
                if (obj.contains("organism")) {
                    result = obj["organism"].toString();
                    break;
                }
            }
        }
    }
    return result;
}

// ============================================================
// Reply handlers — read the response and emit the result
// ============================================================

static QString accessionFromReply(QNetworkReply *reply)
{
    const QStringList segments = reply->url().path().split('/', Qt::SkipEmptyParts);
    return segments.isEmpty() ? QString() : segments.last();
}

void DdbjClient::processDdbjFetch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit fetchCompleted(accessionFromReply(reply), QString::fromUtf8(reply->readAll()));
    } else {
        emit fetchError(QStringLiteral("DDBJ fetch error: %1").arg(reply->errorString()));
    }
}

void DdbjClient::processDdbjFlatFileFetch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit flatFileCompleted(accessionFromReply(reply), QString::fromUtf8(reply->readAll()));
    } else {
        emit fetchError(QStringLiteral("DDBJ flat-file error: %1").arg(reply->errorString()));
    }
}

void DdbjClient::processDdbjFastaFetch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit fastaCompleted(accessionFromReply(reply), QString::fromUtf8(reply->readAll()));
    } else {
        emit fetchError(QStringLiteral("DDBJ FASTA error: %1").arg(reply->errorString()));
    }
}

void DdbjClient::processDdbjXmlFetch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit xmlCompleted(accessionFromReply(reply), QString::fromUtf8(reply->readAll()));
    } else {
        emit fetchError(QStringLiteral("DDBJ XML error: %1").arg(reply->errorString()));
    }
}
