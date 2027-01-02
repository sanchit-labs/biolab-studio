#include "ProjectLibrary.h"
#include "AccessionValidator.h"

#include <QCryptographicHash>
#include <QDateTime>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSqlDatabase>
#include <QSqlError>
#include <QSqlQuery>
#include <QUrl>
#include <QUuid>

namespace
{
QString nowIso()
{
    return QDateTime::currentDateTimeUtc().toString(Qt::ISODate);
}
}

ProjectLibrary::ProjectLibrary(QObject *parent)
    : QObject(parent)
{
}

ProjectLibrary::~ProjectLibrary()
{
    closeProject();
}

void ProjectLibrary::setError(const QString &message)
{
    m_lastError = message;
    if (!message.isEmpty())
        emit errorOccurred(message);
}

QString ProjectLibrary::lastError() const
{
    return m_lastError;
}

bool ProjectLibrary::backupDatabaseFile(const QString &databasePath, QString &error)
{
    const QFileInfo info(databasePath);
    const QString timestamp = QDateTime::currentDateTimeUtc().toString(QStringLiteral("yyyyMMdd-HHmmss"));
    const QString backupPath = info.absolutePath() + QStringLiteral("/project.sqlite.bak-%1").arg(timestamp);

    if (!QFile::copy(databasePath, backupPath)) {
        error = QStringLiteral("Could not back up project.sqlite before migration (wanted to write %1).")
                    .arg(backupPath);
        return false;
    }

    // Best-effort: also preserve WAL/SHM companion files if the project database
    // was left in WAL mode, so the backup is restorable on its own.
    for (const QString &suffix : {QStringLiteral("-wal"), QStringLiteral("-shm")}) {
        const QString companion = databasePath + suffix;
        if (QFile::exists(companion))
            QFile::copy(companion, backupPath + suffix);
    }

    return true;
}

bool ProjectLibrary::ensureSchema(const QString &databasePath, QString &error)
{
    // First, check (via a short-lived read-only connection) whether this
    // project's database has already been migrated by this class before.
    bool needsMigration = true;
    {
        const QString checkConnection =
            QStringLiteral("biolab-project-library-check-")
            + QUuid::createUuid().toString(QUuid::WithoutBraces);
        QSqlDatabase checkDb = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), checkConnection);
        checkDb.setDatabaseName(databasePath);
        checkDb.setConnectOptions(QStringLiteral("QSQLITE_OPEN_READONLY"));
        if (checkDb.open()) {
            needsMigration = !checkDb.tables(QSql::Tables).contains(QStringLiteral("schema_migrations"));
            checkDb.close();
        }
    }
    QSqlDatabase::removeDatabase(QStringLiteral("biolab-project-library-check-temp-unused"));

    if (needsMigration && !backupDatabaseFile(databasePath, error))
        return false;

    QSqlDatabase db = QSqlDatabase::database(m_connectionName);

    QSqlQuery query(db);
    const bool ok =
        query.exec(QStringLiteral(
            "CREATE TABLE IF NOT EXISTS schema_migrations ("
            "  version INTEGER PRIMARY KEY,"
            "  applied_at TEXT NOT NULL,"
            "  description TEXT"
            ")"))
        && query.exec(QStringLiteral(
            "CREATE TABLE IF NOT EXISTS documents ("
            "  id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "  original_path TEXT NOT NULL,"
            "  stored_path TEXT NOT NULL,"
            "  sha256 TEXT NOT NULL,"
            "  title TEXT,"
            "  linked_accession TEXT,"
            "  imported_at TEXT NOT NULL"
            ")"))
        && query.exec(QStringLiteral(
            "CREATE TABLE IF NOT EXISTS notes ("
            "  id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "  target_type TEXT NOT NULL,"
            "  target_id TEXT,"
            "  body TEXT NOT NULL,"
            "  created_at TEXT NOT NULL,"
            "  updated_at TEXT NOT NULL"
            ")"))
        && query.exec(QStringLiteral(
            "CREATE TABLE IF NOT EXISTS citations ("
            "  id INTEGER PRIMARY KEY AUTOINCREMENT,"
            "  title TEXT NOT NULL,"
            "  authors TEXT,"
            "  journal TEXT,"
            "  year INTEGER,"
            "  doi TEXT,"
            "  pmid TEXT,"
            "  accession TEXT,"
            "  added_at TEXT NOT NULL"
            ")"));

    if (!ok) {
        error = QStringLiteral("Could not create project-library tables: %1").arg(query.lastError().text());
        return false;
    }

    if (needsMigration) {
        QSqlQuery insertVersion(db);
        insertVersion.prepare(QStringLiteral(
            "INSERT OR IGNORE INTO schema_migrations (version, applied_at, description) "
            "VALUES (1, :appliedAt, :description)"));
        insertVersion.bindValue(QStringLiteral(":appliedAt"), nowIso());
        insertVersion.bindValue(QStringLiteral(":description"),
                                 QStringLiteral("Phase 8: documents, notes, citations tables"));
        if (!insertVersion.exec()) {
            error = QStringLiteral("Could not record schema migration: %1").arg(insertVersion.lastError().text());
            return false;
        }
    }

    return true;
}

bool ProjectLibrary::openProject(const QString &projectDirectory)
{
    closeProject();

    const QDir projectDir(projectDirectory);
    const QString databasePath = projectDir.filePath(QStringLiteral("project.sqlite"));

    if (!QFileInfo::exists(databasePath) || !QFileInfo::exists(projectDir.filePath(QStringLiteral("project.json")))) {
        setError(QStringLiteral("This folder is not a BioLab Studio project: project.json or project.sqlite is missing."));
        return false;
    }

    m_connectionName =
        QStringLiteral("biolab-project-library-")
        + QUuid::createUuid().toString(QUuid::WithoutBraces);

    QSqlDatabase db = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), m_connectionName);
    db.setDatabaseName(databasePath);
    if (!db.open()) {
        setError(QStringLiteral("Cannot open project.sqlite: %1").arg(db.lastError().text()));
        QSqlDatabase::removeDatabase(m_connectionName);
        m_connectionName.clear();
        return false;
    }

    QString schemaError;
    if (!ensureSchema(databasePath, schemaError)) {
        setError(schemaError);
        db.close();
        QSqlDatabase::removeDatabase(m_connectionName);
        m_connectionName.clear();
        return false;
    }

    m_projectDirectory = projectDir.absolutePath();
    m_isOpen = true;
    setError(QString());
    emit projectOpened(m_projectDirectory);
    return true;
}

void ProjectLibrary::closeProject()
{
    if (!m_isOpen)
        return;

    {
        QSqlDatabase db = QSqlDatabase::database(m_connectionName, false);
        if (db.isValid())
            db.close();
    }
    QSqlDatabase::removeDatabase(m_connectionName);

    m_connectionName.clear();
    m_projectDirectory.clear();
    m_isOpen = false;
}

QJsonObject ProjectLibrary::importDocument(const QString &localPdfPath, const QString &title)
{
    if (!m_isOpen) {
        setError(QStringLiteral("No project is open."));
        return QJsonObject{{"error", m_lastError}};
    }

    QFileInfo sourceInfo(localPdfPath);
    if (!sourceInfo.isFile()) {
        setError(QStringLiteral("File does not exist: %1").arg(localPdfPath));
        return QJsonObject{{"error", m_lastError}};
    }
    if (sourceInfo.suffix().compare(QStringLiteral("pdf"), Qt::CaseInsensitive) != 0) {
        setError(QStringLiteral("Only PDF files are supported for import: %1").arg(localPdfPath));
        return QJsonObject{{"error", m_lastError}};
    }

    QFile sourceFile(sourceInfo.absoluteFilePath());
    if (!sourceFile.open(QIODevice::ReadOnly)) {
        setError(QStringLiteral("Cannot read file: %1").arg(sourceFile.errorString()));
        return QJsonObject{{"error", m_lastError}};
    }
    const QByteArray sha256 = QCryptographicHash::hash(sourceFile.readAll(), QCryptographicHash::Sha256).toHex();
    sourceFile.close();

    const QString documentsDir = m_projectDirectory + QStringLiteral("/input/documents");
    QDir().mkpath(documentsDir);

    const QString storedFileName =
        QString::fromLatin1(sha256.left(16)) + QStringLiteral("_") + sourceInfo.fileName();
    const QString storedAbsolutePath = documentsDir + QStringLiteral("/") + storedFileName;
    const QString storedRelativePath = QStringLiteral("input/documents/") + storedFileName;

    if (!QFileInfo::exists(storedAbsolutePath)) {
        if (!QFile::copy(sourceInfo.absoluteFilePath(), storedAbsolutePath)) {
            setError(QStringLiteral("Could not copy PDF into the project."));
            return QJsonObject{{"error", m_lastError}};
        }
    }

    const QString resolvedTitle = title.isEmpty() ? sourceInfo.completeBaseName() : title;
    const QString importedAt = nowIso();

    QSqlDatabase db = QSqlDatabase::database(m_connectionName);
    QSqlQuery query(db);
    query.prepare(QStringLiteral(
        "INSERT INTO documents (original_path, stored_path, sha256, title, linked_accession, imported_at) "
        "VALUES (:originalPath, :storedPath, :sha256, :title, NULL, :importedAt)"));
    query.bindValue(QStringLiteral(":originalPath"), sourceInfo.absoluteFilePath());
    query.bindValue(QStringLiteral(":storedPath"), storedRelativePath);
    query.bindValue(QStringLiteral(":sha256"), QString::fromLatin1(sha256));
    query.bindValue(QStringLiteral(":title"), resolvedTitle);
    query.bindValue(QStringLiteral(":importedAt"), importedAt);

    if (!query.exec()) {
        setError(QStringLiteral("Could not catalogue document: %1").arg(query.lastError().text()));
        return QJsonObject{{"error", m_lastError}};
    }

    setError(QString());
    QJsonObject result;
    result["id"] = query.lastInsertId().toLongLong();
    result["storedPath"] = storedRelativePath;
    result["sha256"] = QString::fromLatin1(sha256);
    result["title"] = resolvedTitle;
    result["importedAt"] = importedAt;
    return result;
}

QJsonArray ProjectLibrary::listDocuments()
{
    QJsonArray results;
    if (!m_isOpen) {
        setError(QStringLiteral("No project is open."));
        return results;
    }

    QSqlDatabase db = QSqlDatabase::database(m_connectionName);
    QSqlQuery query(db);
    if (!query.exec(QStringLiteral(
            "SELECT id, original_path, stored_path, sha256, title, linked_accession, imported_at "
            "FROM documents ORDER BY imported_at DESC"))) {
        setError(QStringLiteral("Could not list documents: %1").arg(query.lastError().text()));
        return results;
    }

    while (query.next()) {
        QJsonObject row;
        row["id"] = query.value(0).toLongLong();
        row["originalPath"] = query.value(1).toString();
        row["storedPath"] = query.value(2).toString();
        row["sha256"] = query.value(3).toString();
        row["title"] = query.value(4).toString();
        row["linkedAccession"] = query.value(5).toString();
        row["importedAt"] = query.value(6).toString();
        results.append(row);
    }
    setError(QString());
    return results;
}

bool ProjectLibrary::openDocumentExternally(qint64 documentId)
{
    if (!m_isOpen) {
        setError(QStringLiteral("No project is open."));
        return false;
    }

    QSqlDatabase db = QSqlDatabase::database(m_connectionName);
    QSqlQuery query(db);
    query.prepare(QStringLiteral("SELECT stored_path FROM documents WHERE id = :id"));
    query.bindValue(QStringLiteral(":id"), documentId);
    if (!query.exec() || !query.next()) {
        setError(QStringLiteral("No document with id %1.").arg(documentId));
        return false;
    }

    const QString absolutePath = m_projectDirectory + QStringLiteral("/") + query.value(0).toString();
    if (!QFileInfo::exists(absolutePath)) {
        setError(QStringLiteral("The document file is missing from the project folder: %1").arg(absolutePath));
        return false;
    }

    setError(QString());
    return QDesktopServices::openUrl(QUrl::fromLocalFile(absolutePath));
}

bool ProjectLibrary::deleteDocument(qint64 documentId)
{
    if (!m_isOpen) {
        setError(QStringLiteral("No project is open."));
        return false;
    }

    QSqlDatabase db = QSqlDatabase::database(m_connectionName);
    QSqlQuery query(db);
    query.prepare(QStringLiteral("DELETE FROM documents WHERE id = :id"));
    query.bindValue(QStringLiteral(":id"), documentId);
    if (!query.exec()) {
        setError(QStringLiteral("Could not delete document: %1").arg(query.lastError().text()));
        return false;
    }
    setError(QString());
    return query.numRowsAffected() > 0;
}

qint64 ProjectLibrary::addNote(const QString &targetType, const QString &targetId, const QString &body)
{
    if (!m_isOpen) {
        setError(QStringLiteral("No project is open."));
        return -1;
    }
    if (targetType.trimmed().isEmpty() || body.trimmed().isEmpty()) {
        setError(QStringLiteral("A note needs a target type and non-empty body."));
        return -1;
    }

    const QString timestamp = nowIso();
    QSqlDatabase db = QSqlDatabase::database(m_connectionName);
    QSqlQuery query(db);
    query.prepare(QStringLiteral(
        "INSERT INTO notes (target_type, target_id, body, created_at, updated_at) "
        "VALUES (:targetType, :targetId, :body, :createdAt, :updatedAt)"));
    query.bindValue(QStringLiteral(":targetType"), targetType);
    // Bind as a non-null (possibly empty) string: a null QVariant would store SQL
    // NULL, and "target_id = NULL" never matches in listNotes()'s WHERE clause.
    query.bindValue(QStringLiteral(":targetId"), targetId.isNull() ? QStringLiteral("") : targetId);
    query.bindValue(QStringLiteral(":body"), body);
    query.bindValue(QStringLiteral(":createdAt"), timestamp);
    query.bindValue(QStringLiteral(":updatedAt"), timestamp);

    if (!query.exec()) {
        setError(QStringLiteral("Could not add note: %1").arg(query.lastError().text()));
        return -1;
    }
    setError(QString());
    return query.lastInsertId().toLongLong();
}

QJsonArray ProjectLibrary::listNotes(const QString &targetType, const QString &targetId)
{
    QJsonArray results;
    if (!m_isOpen) {
        setError(QStringLiteral("No project is open."));
        return results;
    }

    QSqlDatabase db = QSqlDatabase::database(m_connectionName);
    QSqlQuery query(db);
    query.prepare(QStringLiteral(
        "SELECT id, target_type, target_id, body, created_at, updated_at FROM notes "
        "WHERE target_type = :targetType AND target_id = :targetId ORDER BY updated_at DESC"));
    query.bindValue(QStringLiteral(":targetType"), targetType);
    query.bindValue(QStringLiteral(":targetId"), targetId.isNull() ? QStringLiteral("") : targetId);

    if (!query.exec()) {
        setError(QStringLiteral("Could not list notes: %1").arg(query.lastError().text()));
        return results;
    }

    while (query.next()) {
        QJsonObject row;
        row["id"] = query.value(0).toLongLong();
        row["targetType"] = query.value(1).toString();
        row["targetId"] = query.value(2).toString();
        row["body"] = query.value(3).toString();
        row["createdAt"] = query.value(4).toString();
        row["updatedAt"] = query.value(5).toString();
        results.append(row);
    }
    setError(QString());
    return results;
}

bool ProjectLibrary::updateNote(qint64 noteId, const QString &body)
{
    if (!m_isOpen) {
        setError(QStringLiteral("No project is open."));
        return false;
    }
    if (body.trimmed().isEmpty()) {
        setError(QStringLiteral("A note's body cannot be empty."));
        return false;
    }

    QSqlDatabase db = QSqlDatabase::database(m_connectionName);
    QSqlQuery query(db);
    query.prepare(QStringLiteral("UPDATE notes SET body = :body, updated_at = :updatedAt WHERE id = :id"));
    query.bindValue(QStringLiteral(":body"), body);
    query.bindValue(QStringLiteral(":updatedAt"), nowIso());
    query.bindValue(QStringLiteral(":id"), noteId);

    if (!query.exec()) {
        setError(QStringLiteral("Could not update note: %1").arg(query.lastError().text()));
        return false;
    }
    setError(QString());
    return query.numRowsAffected() > 0;
}

bool ProjectLibrary::deleteNote(qint64 noteId)
{
    if (!m_isOpen) {
        setError(QStringLiteral("No project is open."));
        return false;
    }

    QSqlDatabase db = QSqlDatabase::database(m_connectionName);
    QSqlQuery query(db);
    query.prepare(QStringLiteral("DELETE FROM notes WHERE id = :id"));
    query.bindValue(QStringLiteral(":id"), noteId);
    if (!query.exec()) {
        setError(QStringLiteral("Could not delete note: %1").arg(query.lastError().text()));
        return false;
    }
    setError(QString());
    return query.numRowsAffected() > 0;
}

qint64 ProjectLibrary::addCitation(const QJsonObject &fields)
{
    if (!m_isOpen) {
        setError(QStringLiteral("No project is open."));
        return -1;
    }

    const QString title = fields.value(QStringLiteral("title")).toString();
    if (title.trimmed().isEmpty()) {
        setError(QStringLiteral("A citation needs at least a title."));
        return -1;
    }

    QSqlDatabase db = QSqlDatabase::database(m_connectionName);
    QSqlQuery query(db);
    query.prepare(QStringLiteral(
        "INSERT INTO citations (title, authors, journal, year, doi, pmid, accession, added_at) "
        "VALUES (:title, :authors, :journal, :year, :doi, :pmid, :accession, :addedAt)"));
    query.bindValue(QStringLiteral(":title"), title);
    query.bindValue(QStringLiteral(":authors"), fields.value(QStringLiteral("authors")).toString());
    query.bindValue(QStringLiteral(":journal"), fields.value(QStringLiteral("journal")).toString());
    const int year = fields.value(QStringLiteral("year")).toInt(0);
    query.bindValue(QStringLiteral(":year"), year > 0 ? QVariant(year) : QVariant(QMetaType(QMetaType::Int)));
    query.bindValue(QStringLiteral(":doi"), fields.value(QStringLiteral("doi")).toString());
    query.bindValue(QStringLiteral(":pmid"), fields.value(QStringLiteral("pmid")).toString());
    query.bindValue(QStringLiteral(":accession"), fields.value(QStringLiteral("accession")).toString());
    query.bindValue(QStringLiteral(":addedAt"), nowIso());

    if (!query.exec()) {
        setError(QStringLiteral("Could not add citation: %1").arg(query.lastError().text()));
        return -1;
    }
    setError(QString());
    return query.lastInsertId().toLongLong();
}

QJsonArray ProjectLibrary::listCitations()
{
    QJsonArray results;
    if (!m_isOpen) {
        setError(QStringLiteral("No project is open."));
        return results;
    }

    QSqlDatabase db = QSqlDatabase::database(m_connectionName);
    QSqlQuery query(db);
    if (!query.exec(QStringLiteral(
            "SELECT id, title, authors, journal, year, doi, pmid, accession, added_at "
            "FROM citations ORDER BY added_at DESC"))) {
        setError(QStringLiteral("Could not list citations: %1").arg(query.lastError().text()));
        return results;
    }

    while (query.next()) {
        QJsonObject row;
        row["id"] = query.value(0).toLongLong();
        row["title"] = query.value(1).toString();
        row["authors"] = query.value(2).toString();
        row["journal"] = query.value(3).toString();
        row["year"] = query.value(4).isNull() ? QJsonValue() : QJsonValue(query.value(4).toInt());
        row["doi"] = query.value(5).toString();
        row["pmid"] = query.value(6).toString();
        row["accession"] = query.value(7).toString();
        row["addedAt"] = query.value(8).toString();
        results.append(row);
    }
    setError(QString());
    return results;
}

bool ProjectLibrary::deleteCitation(qint64 citationId)
{
    if (!m_isOpen) {
        setError(QStringLiteral("No project is open."));
        return false;
    }

    QSqlDatabase db = QSqlDatabase::database(m_connectionName);
    QSqlQuery query(db);
    query.prepare(QStringLiteral("DELETE FROM citations WHERE id = :id"));
    query.bindValue(QStringLiteral(":id"), citationId);
    if (!query.exec()) {
        setError(QStringLiteral("Could not delete citation: %1").arg(query.lastError().text()));
        return false;
    }
    setError(QString());
    return query.numRowsAffected() > 0;
}

QJsonObject ProjectLibrary::validateAccessionLink(const QString &accession, const QString &database)
{
    AccessionValidator::Database db;
    if (!AccessionValidator::parseDatabaseName(database, db)) {
        return QJsonObject{
            {"valid", false},
            {"url", QString()},
            {"error", QStringLiteral("Unknown database: %1 (expected NCBI, ENA, DDBJ, or UniProt)").arg(database)},
        };
    }

    const bool valid = AccessionValidator::isValidAccession(accession, db);
    QJsonObject result;
    result["valid"] = valid;
    result["url"] = valid ? AccessionValidator::canonicalUrl(accession, db) : QString();
    if (!valid)
        result["error"] = QStringLiteral("'%1' is not a recognized %2 accession format.").arg(accession, database);
    return result;
}
