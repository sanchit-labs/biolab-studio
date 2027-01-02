#pragma once

#include <QObject>
#include <QNetworkAccessManager>
#include <QNetworkRequest>
#include <QUrl>
#include <QString>
#include <QJsonObject>

class LiteratureSearch : public QObject
{
    Q_OBJECT

public:
    explicit LiteratureSearch(QObject *parent = nullptr);
    ~LiteratureSearch();

    // === PubMed search ===

    Q_INVOKABLE void searchPubMed(const QString &term);
    Q_INVOKABLE void searchByPMID(const QString &pmid);
    Q_INVOKABLE void searchByAuthor(const QString &author, int year = 0);
    Q_INVOKABLE void searchByJournal(const QString &journal, int year = 0);

    // === PubMed EFetch ===

    Q_INVOKABLE void fetchPubMedAbstracts(const QString &ids);
    Q_INVOKABLE void fetchPubMedFullText(const QString &pmcid);

    // === Europe PMC search ===

    Q_INVOKABLE void searchEuropePMC(const QString &term, int yearFrom = 0, int yearTo = 0);

signals:
    // PubMed search results
    void pubMedSearchCompleted(const QJsonObject &results, const QString &error);
    void pubMedSummaryCompleted(const QJsonObject &summary, const QString &error);
    void pubMedAbstractsCompleted(const QJsonObject &abstracts, const QString &error);

    // Europe PMC results
    void europePMCSearchCompleted(const QJsonObject &results, const QString &error);

    // PMC full-text result
    void pubMedFullTextCompleted(const QString &xml, const QString &error);

private:
    void processPubMedSearch(class QNetworkReply *reply);
    void processPubMedSummaryByPMID(class QNetworkReply *reply);
    void processPubMedFetchAbstracts(class QNetworkReply *reply);
    void processPubMedFullText(class QNetworkReply *reply);
    void processEuropePMCSearch(class QNetworkReply *reply);

    QString buildEuropePMCQuery(const QString &term, int yearFrom, int yearTo);
    QJsonObject parsePubMedSearch(const QString &jsonText);
    QJsonObject parsePubMedSummary(const QString &jsonText);
    QJsonObject parseEuropePMC(const QString &jsonText);

    QNetworkAccessManager *m_networkManager;
};