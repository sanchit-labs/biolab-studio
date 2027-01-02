#include "LiteratureSearch.h"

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

LiteratureSearch::LiteratureSearch(QObject *parent)
    : QObject(parent)
    , m_networkManager(new QNetworkAccessManager(this))
{
}

LiteratureSearch::~LiteratureSearch()
{
}

// ============================================================
// PubMed search via NCBI E-utilities ESearch
// ============================================================

void LiteratureSearch::searchPubMed(const QString &term)
{
    QUrl url("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi");
    QUrlQuery query;
    query.addQueryItem("db", "pubmed");
    query.addQueryItem("term", term);
    query.addQueryItem("retmode", "json");
    url.setQuery(query);

    QNetworkRequest request(url);
    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processPubMedSearch(reply);
        reply->deleteLater();
    });
}

void LiteratureSearch::searchByPMID(const QString &pmid)
{
    QUrl url("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esummary.fcgi");
    QUrlQuery query;
    query.addQueryItem("db", "pubmed");
    query.addQueryItem("id", pmid);
    query.addQueryItem("retmode", "json");
    url.setQuery(query);

    QNetworkRequest request(url);
    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processPubMedSummaryByPMID(reply);
        reply->deleteLater();
    });
}

void LiteratureSearch::searchByAuthor(const QString &author, int year /* = 0 */)
{
    QString term = author + QStringLiteral("[Author]");
    if (year > 0) {
        term += QStringLiteral(" AND %1[Date - Publication]").arg(year);
    }
    searchPubMed(term);
}

void LiteratureSearch::searchByJournal(const QString &journal, int year /* = 0 */)
{
    QString term = journal + QStringLiteral("[Journal]");
    if (year > 0) {
        term += QStringLiteral(" AND %1[Date - Publication]").arg(year);
    }
    searchPubMed(term);
}

// ============================================================
// EFetch for PubMed — retrieve article abstracts
// ============================================================

void LiteratureSearch::fetchPubMedAbstracts(const QString &ids)
{
    QUrl url("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi");
    QUrlQuery query;
    query.addQueryItem("db", "pubmed");
    query.addQueryItem("id", ids);
    query.addQueryItem("retmode", "json");
    query.addQueryItem("rettype", "abstract");
    url.setQuery(query);

    QNetworkRequest request(url);
    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processPubMedFetchAbstracts(reply);
        reply->deleteLater();
    });
}

void LiteratureSearch::fetchPubMedFullText(const QString &pmcid)
{
    // PMC full-text retrieval via E-utilities
    QUrl url("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi");
    QUrlQuery query;
    query.addQueryItem("db", "pmc");
    query.addQueryItem("id", pmcid);
    query.addQueryItem("retmode", "xml");
    url.setQuery(query);

    QNetworkRequest request(url);
    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processPubMedFullText(reply);
        reply->deleteLater();
    });
}

// ============================================================
// Europe PMC search
// ============================================================

void LiteratureSearch::searchEuropePMC(const QString &term, int yearFrom, int yearTo)
{
    // Europe PMC REST API
    QString baseUrl = "https://www.ebi.ac.uk/europepmc/webservices/rest/search";
    QString query = buildEuropePMCQuery(term, yearFrom, yearTo);

    QUrl url(baseUrl);
    QUrlQuery q;
    q.addQueryItem("query", query);
    q.addQueryItem("format", "json");
    q.addQueryItem("resulttype", "core");
    url.setQuery(q);

    QNetworkRequest request(url);
    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processEuropePMCSearch(reply);
        reply->deleteLater();
    });
}

// ============================================================
// Internal: build Europe PMC query string
// ============================================================

QString LiteratureSearch::buildEuropePMCQuery(const QString &term, int yearFrom, int yearTo)
{
    if (yearFrom <= 0 && yearTo <= 0)
        return term;
    // PUB_YEAR takes a closed range, so an open end becomes a wide bound.
    return QStringLiteral("(%1) AND PUB_YEAR:[%2 TO %3]")
        .arg(term)
        .arg(yearFrom > 0 ? yearFrom : 1000)
        .arg(yearTo > 0 ? yearTo : 3000);
}

// ============================================================
// Internal: parse PubMed ESearch JSON response
// ============================================================

QJsonObject LiteratureSearch::parsePubMedSearch(const QString &jsonText)
{
    QJsonDocument doc = QJsonDocument::fromJson(jsonText.toUtf8());
    if (doc.isObject()) {
        return doc.object().value("esearchresult").toObject();
    }
    return QJsonObject();
}

// ============================================================
// Internal: parse PubMed ESummary JSON response
// ============================================================

QJsonObject LiteratureSearch::parsePubMedSummary(const QString &jsonText)
{
    QJsonDocument doc = QJsonDocument::fromJson(jsonText.toUtf8());
    if (doc.isObject()) {
        return doc.object().value("result").toObject();
    }
    return QJsonObject();
}

// ============================================================
// Internal: parse Europe PMC JSON response
// ============================================================

QJsonObject LiteratureSearch::parseEuropePMC(const QString &jsonText)
{
    QJsonDocument doc = QJsonDocument::fromJson(jsonText.toUtf8());
    if (doc.isObject()) {
        return doc.object();
    }
    return QJsonObject();
}

// ============================================================
// Reply handlers — parse the response and emit the result
// ============================================================

void LiteratureSearch::processPubMedSearch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit pubMedSearchCompleted(parsePubMedSearch(QString::fromUtf8(reply->readAll())), QString());
    } else {
        emit pubMedSearchCompleted(QJsonObject(), reply->errorString());
    }
}

void LiteratureSearch::processPubMedSummaryByPMID(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit pubMedSummaryCompleted(parsePubMedSummary(QString::fromUtf8(reply->readAll())), QString());
    } else {
        emit pubMedSummaryCompleted(QJsonObject(), reply->errorString());
    }
}

void LiteratureSearch::processPubMedFetchAbstracts(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        const QString text = QString::fromUtf8(reply->readAll());
        QJsonDocument doc = QJsonDocument::fromJson(text.toUtf8());
        QJsonObject result = doc.isObject() ? doc.object() : QJsonObject{{"text", text}};
        emit pubMedAbstractsCompleted(result, QString());
    } else {
        emit pubMedAbstractsCompleted(QJsonObject(), reply->errorString());
    }
}

void LiteratureSearch::processPubMedFullText(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit pubMedFullTextCompleted(QString::fromUtf8(reply->readAll()), QString());
    } else {
        emit pubMedFullTextCompleted(QString(), reply->errorString());
    }
}

void LiteratureSearch::processEuropePMCSearch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit europePMCSearchCompleted(parseEuropePMC(QString::fromUtf8(reply->readAll())), QString());
    } else {
        emit europePMCSearchCompleted(QJsonObject(), reply->errorString());
    }
}