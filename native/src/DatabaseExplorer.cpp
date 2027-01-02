#include "DatabaseExplorer.h"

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

DatabaseExplorer::DatabaseExplorer(QObject *parent)
    : QObject(parent)
    , m_networkManager(new QNetworkAccessManager(this))
{
}

DatabaseExplorer::~DatabaseExplorer()
{
}

// ============================================================
// NCBI search via E-utilities ESearch
// ============================================================

void DatabaseExplorer::searchNucleotide(const QString &term)
{
    QUrl url("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi");
    QUrlQuery query;
    query.addQueryItem("db", "nuccore");
    query.addQueryItem("term", term);
    query.addQueryItem("retmode", "json");
    url.setQuery(query);

    QNetworkRequest request(url);
    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processNucleotideSearch(reply);
        reply->deleteLater();
    });
}

void DatabaseExplorer::searchProtein(const QString &term)
{
    QUrl url("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi");
    QUrlQuery query;
    query.addQueryItem("db", "protein");
    query.addQueryItem("term", term);
    query.addQueryItem("retmode", "json");
    url.setQuery(query);

    QNetworkRequest request(url);
    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processProteinSearch(reply);
        reply->deleteLater();
    });
}

void DatabaseExplorer::searchGene(const QString &term)
{
    QUrl url("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi");
    QUrlQuery query;
    query.addQueryItem("db", "gene");
    query.addQueryItem("term", term);
    query.addQueryItem("retmode", "json");
    url.setQuery(query);

    QNetworkRequest request(url);
    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processGeneSearch(reply);
        reply->deleteLater();
    });
}

// ============================================================
// EFetch — retrieve full records
// ============================================================

void DatabaseExplorer::fetchNucleotide(const QString &accession, const QString &db)
{
    QUrl url("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi");
    QUrlQuery query;
    query.addQueryItem("db", db.isEmpty() ? "nuccore" : db);
    query.addQueryItem("id", accession);
    query.addQueryItem("rettype", "fasta");
    query.addQueryItem("retmode", "text");
    url.setQuery(query);

    QNetworkRequest request(url);
    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processNucleotideFetch(reply);
        reply->deleteLater();
    });
}

void DatabaseExplorer::fetchProteinRecord(const QString &accession, const QString &db)
{
    QUrl url("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi");
    QUrlQuery query;
    query.addQueryItem("db", db.isEmpty() ? "protein" : db);
    query.addQueryItem("id", accession);
    query.addQueryItem("rettype", "genpept");
    query.addQueryItem("retmode", "text");
    url.setQuery(query);

    QNetworkRequest request(url);
    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processProteinFetch(reply);
        reply->deleteLater();
    });
}

// ============================================================
// ESummary — retrieve metadata
// ============================================================

void DatabaseExplorer::summarizeNucleotide(const QString &accession, const QString &db)
{
    QUrl url("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esummary.fcgi");
    QUrlQuery query;
    query.addQueryItem("db", db.isEmpty() ? "nuccore" : db);
    query.addQueryItem("id", accession);
    query.addQueryItem("retmode", "json");
    url.setQuery(query);

    QNetworkRequest request(url);
    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processNucleotideSummary(reply);
        reply->deleteLater();
    });
}

void DatabaseExplorer::summarizeProtein(const QString &accession, const QString &db)
{
    QUrl url("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esummary.fcgi");
    QUrlQuery query;
    query.addQueryItem("db", db.isEmpty() ? "protein" : db);
    query.addQueryItem("id", accession);
    query.addQueryItem("retmode", "json");
    url.setQuery(query);

    QNetworkRequest request(url);
    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processProteinSummary(reply);
        reply->deleteLater();
    });
}

// ============================================================
// Internal: parse ESearch JSON response
// ============================================================

QJsonObject DatabaseExplorer::parseESearch(const QString &jsonText)
{
    QJsonDocument doc = QJsonDocument::fromJson(jsonText.toUtf8());
    if (doc.isObject()) {
        return doc.object().value("esearchresult").toObject();
    }
    return QJsonObject();
}

// ============================================================
// Internal: parse EFetch FASTA response
// ============================================================

QString DatabaseExplorer::extractSequenceFromFasta(const QString &fastaText)
{
    QStringList lines = fastaText.split('\n', Qt::SkipEmptyParts);
    if (lines.isEmpty()) return {};

    // Skip header line starting with > (though EFetch in text mode may not have it)
    QString sequence;
    bool inSequence = false;

    for (const QString &line : lines) {
        if (line.startsWith('>') || line.isEmpty()) {
            if (inSequence) break; // Done with sequence
            continue;
        }
        inSequence = true;
        sequence += line;
    }

    // Remove whitespace
    sequence.remove(QRegularExpression(QStringLiteral("\\s")));
    return sequence;
}

// ============================================================
// Reply handlers — parse the NCBI response and emit the result
// ============================================================

void DatabaseExplorer::processNucleotideSearch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit nucleotideSearchCompleted(parseESearch(QString::fromUtf8(reply->readAll())), QString());
    } else {
        emit nucleotideSearchCompleted(QJsonObject(), reply->errorString());
    }
}

void DatabaseExplorer::processProteinSearch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit proteinSearchCompleted(parseESearch(QString::fromUtf8(reply->readAll())), QString());
    } else {
        emit proteinSearchCompleted(QJsonObject(), reply->errorString());
    }
}

void DatabaseExplorer::processGeneSearch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit geneSearchCompleted(parseESearch(QString::fromUtf8(reply->readAll())), QString());
    } else {
        emit geneSearchCompleted(QJsonObject(), reply->errorString());
    }
}

void DatabaseExplorer::processNucleotideFetch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit nucleotideFetchCompleted(QString::fromUtf8(reply->readAll()), QString());
    } else {
        emit nucleotideFetchCompleted(QString(), reply->errorString());
    }
}

void DatabaseExplorer::processProteinFetch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit proteinFetchCompleted(QString::fromUtf8(reply->readAll()), QString());
    } else {
        emit proteinFetchCompleted(QString(), reply->errorString());
    }
}

void DatabaseExplorer::processNucleotideSummary(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit nucleotideSummaryCompleted(parseNucleotideSummary(QString::fromUtf8(reply->readAll())), QString());
    } else {
        emit nucleotideSummaryCompleted(QJsonObject(), reply->errorString());
    }
}

void DatabaseExplorer::processProteinSummary(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit proteinSummaryCompleted(parseProteinSummary(QString::fromUtf8(reply->readAll())), QString());
    } else {
        emit proteinSummaryCompleted(QJsonObject(), reply->errorString());
    }
}

// ============================================================
// Internal: parse ESummary JSON response — nucleotide
// ============================================================

QJsonObject DatabaseExplorer::parseNucleotideSummary(const QString &jsonText)
{
    QJsonDocument doc = QJsonDocument::fromJson(jsonText.toUtf8());
    if (doc.isObject()) {
        QJsonObject result = doc.object().value("result").toObject();
        return result;
    }
    return QJsonObject();
}

// ============================================================
// Internal: parse ESummary JSON response — protein
// ============================================================

QJsonObject DatabaseExplorer::parseProteinSummary(const QString &jsonText)
{
    QJsonDocument doc = QJsonDocument::fromJson(jsonText.toUtf8());
    if (doc.isObject()) {
        QJsonObject result = doc.object().value("result").toObject();
        return result;
    }
    return QJsonObject();
}