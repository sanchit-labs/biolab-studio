#pragma once

#include <QObject>
#include <QJsonArray>
#include <QJsonObject>
#include <QString>

// Phase 8 (Reader and project integration): local PDF documents, notes,
// citations, and validated accession links, layered on top of an existing
// BioLab Studio project directory (project.json + project.sqlite).
//
// Unlike LegacyProjectReader (strictly read-only, per MIGRATION_PLAN.md),
// this class writes to the project: it adds new tables (schema_migrations,
// documents, notes, citations) the first time a project is opened through
// it, after first backing up project.sqlite, per this project's "back up
// first and record a schema version" requirement for any write migration.
// It never touches the pre-existing sequences/analyses/sources tables.
//
// There is no Qt PDF module or system PDF text-extraction tool available in
// this build environment (checked: no Qt6::Pdf in the installed SDK, no
// pdftotext/qpdf on PATH). "Local PDF reading" here is therefore honestly
// scoped to importing/cataloguing a PDF into the project and opening it in
// the operating system's own PDF viewer — in-app text extraction/search is
// not implemented, rather than faking it with an unreliable hand-rolled
// PDF parser.
class ProjectLibrary : public QObject
{
    Q_OBJECT

public:
    explicit ProjectLibrary(QObject *parent = nullptr);
    ~ProjectLibrary() override;

    // Opens (and, on first use, migrates) the project at `projectDirectory`.
    // Must succeed before any other method below is used meaningfully.
    Q_INVOKABLE bool openProject(const QString &projectDirectory);
    Q_INVOKABLE void closeProject();
    Q_INVOKABLE QString lastError() const;

    // === Local PDF documents ===

    // Copies `localPdfPath` into the project's input/documents/ folder and
    // catalogues it. Returns a JSON object describing the new row, or an
    // object with an "error" field on failure.
    Q_INVOKABLE QJsonObject importDocument(const QString &localPdfPath, const QString &title = QString());
    Q_INVOKABLE QJsonArray listDocuments();
    // Opens the document in the OS's default PDF viewer (QDesktopServices).
    Q_INVOKABLE bool openDocumentExternally(qint64 documentId);
    Q_INVOKABLE bool deleteDocument(qint64 documentId);

    // === Notes ===
    // targetType/targetId identify what a note is attached to, e.g.
    // ("sequence", "<row id>"), ("citation", "<row id>"), ("accession", "NM_000546"),
    // or ("project", "") for a project-level note.

    Q_INVOKABLE qint64 addNote(const QString &targetType, const QString &targetId, const QString &body);
    Q_INVOKABLE QJsonArray listNotes(const QString &targetType, const QString &targetId);
    Q_INVOKABLE bool updateNote(qint64 noteId, const QString &body);
    Q_INVOKABLE bool deleteNote(qint64 noteId);

    // === Citations ===
    // `fields` may contain: title (required), authors, journal, year, doi, pmid, accession.

    Q_INVOKABLE qint64 addCitation(const QJsonObject &fields);
    Q_INVOKABLE QJsonArray listCitations();
    Q_INVOKABLE bool deleteCitation(qint64 citationId);

    // === Validated accession links ===
    // `database` is one of "NCBI", "ENA", "DDBJ", "UniProt" (case-insensitive).
    // Returns {"valid": bool, "url": "..."} — url is empty when invalid.
    Q_INVOKABLE QJsonObject validateAccessionLink(const QString &accession, const QString &database);

signals:
    void projectOpened(const QString &directory);
    void errorOccurred(const QString &message);

private:
    bool ensureSchema(const QString &databasePath, QString &error);
    bool backupDatabaseFile(const QString &databasePath, QString &error);
    void setError(const QString &message);

    QString m_connectionName;
    QString m_projectDirectory;
    QString m_lastError;
    bool m_isOpen = false;
};
