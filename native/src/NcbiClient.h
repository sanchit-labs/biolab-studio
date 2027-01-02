#pragma once

#include <QDateTime>
#include <QNetworkAccessManager>
#include <QObject>
#include <QString>

class QNetworkReply;

// A C++ NCBI E-utilities client for BioLab Studio.
// Supports ESearch, EFetch, and ESummary via NCBI's public API.
// All operations are asynchronous; results are available through
// Q_PROPERTY bindings in QML.
//
// Threading: Moves to a separate thread via QObject::moveToThread()
// if the caller needs to avoid the main thread. Default is the
// GUI thread with asynchronous QNetworkAccessManager operations.
class NcbiClient final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool isLoading READ isLoading NOTIFY stateChanged)
    Q_PROPERTY(QString errorMessage READ errorMessage NOTIFY stateChanged)
    Q_PROPERTY(bool hasResult READ hasResult NOTIFY stateChanged)
    Q_PROPERTY(QString resultAccession READ resultAccession NOTIFY stateChanged)
    Q_PROPERTY(QString resultDefinition READ resultDefinition NOTIFY stateChanged)
    Q_PROPERTY(qint64 resultLength READ resultLength NOTIFY stateChanged)
    Q_PROPERTY(QString resultDatabase READ resultDatabase NOTIFY stateChanged)
    Q_PROPERTY(QString resultSourceUrl READ resultSourceUrl NOTIFY stateChanged)
    Q_PROPERTY(QString resultRetrievedAt READ resultRetrievedAt NOTIFY stateChanged)
    Q_PROPERTY(QString resultFasta READ resultFasta NOTIFY stateChanged)

public:
    explicit NcbiClient(QObject *parent = nullptr);
    ~NcbiClient();

    bool isLoading() const { return m_isLoading; }
    QString errorMessage() const { return m_errorMessage; }
    bool hasResult() const { return m_hasResult; }
    QString resultAccession() const { return m_accession; }
    QString resultDefinition() const { return m_definition; }
    qint64 resultLength() const { return m_length; }
    QString resultDatabase() const { return m_database; }
    QString resultSourceUrl() const { return m_sourceUrl; }
    QString resultRetrievedAt() const { return m_retrievedAt; }
    QString resultFasta() const { return m_rawFasta; }

    // Search a database by accession term.
    // database: "nuccore", "protein", "gene", "pubmed", "biosample", etc.
    Q_INVOKABLE void fetchAccession(const QString &accession, const QString &database);

    // Cancel any in-flight request.
    Q_INVOKABLE void cancel();

signals:
    void stateChanged();

private:
    void reset();
    void processEsearchReply(QNetworkReply *reply);
    void fetchEFetch();
    void processEFetchReply(QNetworkReply *reply);
    void parseFasta(const QString &fasta);

    // Query utilities
    QString buildESearchUrl(const QString &accession, const QString &database) const;
    QString buildEFetchUrl() const;

    QNetworkAccessManager m_manager;
    QNetworkReply *m_activeReply {nullptr};

    bool m_isLoading {false};
    bool m_hasResult {false};
    QString m_errorMessage;
    QString m_accession;
    QString m_definition;
    qint64 m_length {0};
    QString m_database;
    QStringList m_idList;
    qint64 m_count {0};
    QString m_sourceUrl;
    QString m_retrievedAt;
    QString m_rawFasta;
    QString m_sequence;
};