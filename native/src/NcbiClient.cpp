#include "NcbiClient.h"

#include <QNetworkReply>
#include <QNetworkRequest>
#include <QUrlQuery>
#include <QUrl>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QJsonValue>
#include <QDateTime>
#include <QRegularExpression>
#include <QDebug>

NcbiClient::NcbiClient(QObject *parent)
    : QObject(parent)
    , m_isLoading(false)
    , m_hasResult(false)
    , m_length(0)
{
}

NcbiClient::~NcbiClient()
{
}

void NcbiClient::fetchAccession(const QString &accession, const QString &database)
{
    // Cancel any active request
    cancel();

    m_accession = accession;
    m_database = database;
    m_isLoading = true;
    m_hasResult = false;
    m_length = 0;
    m_errorMessage.clear();
    m_rawFasta.clear();

    emit stateChanged();

    // Build E-utilities ESearch URL to find the accession
    QString esearchUrl = QString("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi")
        + "?db=" + database
        + "&term=" + QUrl::toPercentEncoding(accession)
        + "&retmode=json";

    QNetworkRequest request{QUrl(esearchUrl)};
    m_activeReply = m_manager.get(request);

    QNetworkReply *reply = m_activeReply;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        // Release the slot first: a successful search starts the fetch, which
        // becomes the new active reply.
        m_activeReply = nullptr;
        processEsearchReply(reply);
    });
}

void NcbiClient::cancel()
{
    if (m_activeReply) {
        // abort() emits finished() immediately, so detach before calling it.
        QNetworkReply *reply = m_activeReply;
        m_activeReply = nullptr;
        disconnect(reply, nullptr, this, nullptr);
        reply->abort();
        reply->deleteLater();
        m_isLoading = false;
        m_hasResult = false;
        m_errorMessage.clear();
        emit stateChanged();
    }
}

void NcbiClient::processEsearchReply(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        const QJsonValue searchResult =
            QJsonDocument::fromJson(reply->readAll()).object().value(QStringLiteral("esearchresult"));
        if (!searchResult.isObject()) {
            m_isLoading = false;
            m_errorMessage = QStringLiteral("NCBI returned a response that could not be read.");
            emit stateChanged();
        } else {
            const QJsonObject sr = searchResult.toObject();
            m_idList.clear();
            for (const QJsonValue &id : sr["idlist"].toArray())
                m_idList.append(id.toString());
            m_count = sr["count"].toString().toLongLong();

            // If we got results, fetch the full record via EFetch
            if (!m_idList.isEmpty()) {
                fetchEFetch();
            } else {
                m_isLoading = false;
                m_errorMessage = QStringLiteral("No record found for %1 in %2.")
                    .arg(m_accession, m_database);
                emit stateChanged();
            }
        }
    } else {
        qWarning() << "NCBI ESearch network error:" << reply->errorString();
        m_isLoading = false;
        m_errorMessage = QStringLiteral("NCBI network error: %1").arg(reply->errorString());
        m_hasResult = false;
        emit stateChanged();
    }
    reply->deleteLater();
}

void NcbiClient::fetchEFetch()
{
    // FASTA for nucleotide and protein; PubMed has no FASTA form, and the other
    // databases answer with a plain-text summary of the record.
    const QString returnType =
        m_database == QLatin1String("pubmed") ? QStringLiteral("abstract") : QStringLiteral("fasta");
    m_sourceUrl = QStringLiteral("https://www.ncbi.nlm.nih.gov/%1/%2").arg(m_database, m_idList.first());

    QString efetchUrl = QStringLiteral("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi")
        + "?db=" + m_database
        + "&id=" + m_idList.first()
        + "&rettype=" + returnType
        + "&retmode=text";

    QNetworkRequest request{QUrl(efetchUrl)};
    m_activeReply = m_manager.get(request);

    QNetworkReply *reply = m_activeReply;
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        m_activeReply = nullptr;
        processEFetchReply(reply);
    });
}

void NcbiClient::processEFetchReply(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        m_rawFasta = QString::fromUtf8(reply->readAll());
        parseFasta(m_rawFasta);

        m_isLoading = false;
        m_hasResult = true;
        m_retrievedAt = QDateTime::currentDateTimeUtc().toString(Qt::ISODate);
        emit stateChanged();
    } else {
        qWarning() << "NCBI EFetch network error:" << reply->errorString();
        m_isLoading = false;
        m_errorMessage = QStringLiteral("NCBI fetch failed: %1").arg(reply->errorString());
        m_hasResult = false;
        emit stateChanged();
    }
    reply->deleteLater();
}

void NcbiClient::parseFasta(const QString &fasta)
{
    m_sequence.clear();
    m_length = 0;

    const QStringList lines = fasta.split(QLatin1Char('\n'), Qt::SkipEmptyParts);
    if (lines.isEmpty()) {
        m_definition.clear();
        return;
    }

    // Gene, PubMed and BioSample records are plain text, not sequences.
    if (!lines.first().startsWith(QLatin1Char('>'))) {
        m_definition = lines.first().trimmed();
        return;
    }

    // ">NM_000546.6 Homo sapiens tumor protein p53…" or ">sp|P01308.1|INS_HUMAN …"
    const QString header = lines.first().mid(1).trimmed();
    const QString identifier = header.section(QLatin1Char(' '), 0, 0);
    m_definition = header.section(QLatin1Char(' '), 1);
    const QStringList parts = identifier.split(QLatin1Char('|'), Qt::SkipEmptyParts);
    m_accession = parts.size() > 1 ? parts.at(1) : identifier;

    // Extract sequence from remaining lines
    for (int i = 1; i < lines.size(); ++i) {
        m_sequence += lines[i];
    }

    // Remove whitespace and newlines from sequence
    m_sequence.remove(QRegularExpression(QStringLiteral("\\s")));

    m_length = m_sequence.length();
}
