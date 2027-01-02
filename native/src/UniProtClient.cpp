#include "UniProtClient.h"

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

UniProtClient::UniProtClient(QObject *parent)
    : QObject(parent)
    , m_networkManager(new QNetworkAccessManager(this))
{
}

UniProtClient::~UniProtClient()
{
}

// ============================================================
// UniProt REST API — Protein search and retrieval
// Official documentation: https://www.uniprot.org/api
// ============================================================

void UniProtClient::searchByKeyword(const QString &keyword)
{
    // UniProt search endpoint
    QString urlString = QString("https://rest.uniprot.org/uniprotkb/search?query=%1&format=json")
        .arg(QUrl::toPercentEncoding(keyword));
    QUrl url(urlString);
    QNetworkRequest request(url);

    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processUniProtSearch(reply);
        reply->deleteLater();
    });
}

void UniProtClient::searchByAccession(const QString &accession)
{
    // UniProt entry retrieval by ACCESSION
    QString urlString = QString("https://rest.uniprot.org/uniprotkb/%1?format=json").arg(accession);
    QUrl url(urlString);
    QNetworkRequest request(url);

    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        processUniProtEntry(reply);
        reply->deleteLater();
    });
}

void UniProtClient::searchByGene(const QString &geneName, const QString &organism /* = QString() */)
{
    QString query = QString("gene:%1").arg(geneName);
    if (!organism.isEmpty()) {
        query += QString(" AND organism:%1").arg(organism);
    }
    searchByKeyword(query);
}

// ============================================================
// Internal: Parse UniProt JSON search response
// ============================================================

QJsonObject UniProtClient::parseUniProtSearch(const QString &jsonText)
{
    QJsonDocument doc = QJsonDocument::fromJson(jsonText.toUtf8());
    if (doc.isObject()) {
        return doc.object();
    }
    return QJsonObject();
}

// ============================================================
// Internal: Parse UniProt entry JSON response
// Extracts key protein information
// ============================================================

QString UniProtClient::extractUniProtAccession(const QString &jsonText)
{
    QJsonDocument doc = QJsonDocument::fromJson(jsonText.toUtf8());
    if (doc.isObject()) {
        QJsonObject obj = doc.object();
        // Try different accession fields
        if (obj.contains("primaryAccession")) {
            return obj["primaryAccession"].toString();
        }
        if (obj.contains("accession")) {
            QJsonValue acc = obj["accession"];
            if (acc.isArray()) {
                return acc.toArray().first().toString();
            }
            return acc.toString();
        }
    }
    return {};
}

QString UniProtClient::extractUniProtProteinName(const QString &jsonText)
{
    QJsonDocument doc = QJsonDocument::fromJson(jsonText.toUtf8());
    if (doc.isObject()) {
        QJsonObject obj = doc.object();
        if (obj.contains("protein")) {
            QJsonObject protein = obj["protein"].toObject();
            if (protein.contains("recommendedName")) {
                QJsonObject recName = protein["recommendedName"].toObject();
                if (recName.contains("fullName")) {
                    return recName["fullName"].toObject().value("value").toString();
                }
            }
        }
    }
    return {};
}

QString UniProtClient::extractUniProtOrganism(const QString &jsonText)
{
    QJsonDocument doc = QJsonDocument::fromJson(jsonText.toUtf8());
    if (doc.isObject()) {
        QJsonObject obj = doc.object();
        if (obj.contains("organism")) {
            QJsonObject organism = obj["organism"].toObject();
            if (organism.contains("scientificName")) {
                return organism["scientificName"].toString();
            }
        }
    }
    return {};
}

QString UniProtClient::extractUniProtSequenceLength(const QString &jsonText)
{
    QJsonDocument doc = QJsonDocument::fromJson(jsonText.toUtf8());
    if (doc.isObject()) {
        QJsonObject obj = doc.object();
        if (obj.contains("sequence")) {
            QJsonObject seq = obj["sequence"].toObject();
            if (seq.contains("length")) {
                return QString::number(seq["length"].toInt());
            }
        }
        // Also check in protein block
        if (obj.contains("protein")) {
            QJsonObject protein = obj["protein"].toObject();
            if (protein.contains("sequence")) {
                QJsonObject seq = protein["sequence"].toObject();
                if (seq.contains("length")) {
                    return QString::number(seq["length"].toInt());
                }
            }
        }
    }
    return {};
}

QString UniProtClient::extractUniProtGeneNames(const QString &jsonText)
{
    QJsonDocument doc = QJsonDocument::fromJson(jsonText.toUtf8());
    if (doc.isObject()) {
        QJsonObject obj = doc.object();
        QStringList geneNames;

        // Gene names can be in various locations
        if (obj.contains("genes")) {
            QJsonArray genes = obj["genes"].toArray();
            for (const QJsonValue &gene : genes) {
                if (gene.isObject()) {
                    QJsonObject g = gene.toObject();
                    if (g.contains("geneName")) {
                        QJsonObject gn = g["geneName"].toObject();
                        if (gn.contains("value")) {
                            geneNames.append(gn["value"].toString());
                        }
                    }
                }
            }
        }

        // Also check under top-level geneName
        if (obj.contains("geneName")) {
            QJsonObject gn = obj["geneName"].toObject();
            if (gn.contains("value")) {
                geneNames.append(gn["value"].toString());
            }
        }

        return geneNames.join(QStringLiteral(", "));
    }
    return {};
}

// ============================================================
// Reply handlers — read the response and emit the result
// ============================================================

void UniProtClient::processUniProtSearch(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        emit searchCompleted(parseUniProtSearch(QString::fromUtf8(reply->readAll())), QString());
    } else {
        emit searchCompleted(QJsonObject(), reply->errorString());
        emit fetchError(QStringLiteral("UniProt search error: %1").arg(reply->errorString()));
    }
}

void UniProtClient::processUniProtEntry(QNetworkReply *reply)
{
    if (reply->error() == QNetworkReply::NoError) {
        const QString data = QString::fromUtf8(reply->readAll());
        emit entryRetrieved(extractUniProtAccession(data), data, QString());
    } else {
        emit entryRetrieved(QString(), QString(), reply->errorString());
        emit fetchError(QStringLiteral("UniProt accession error: %1").arg(reply->errorString()));
    }
}