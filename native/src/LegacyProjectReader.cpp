#include "LegacyProjectReader.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonParseError>
#include <QSqlDatabase>
#include <QSqlError>
#include <QSqlQuery>
#include <QUuid>

namespace {
bool rowCount(QSqlDatabase &database, const QString &table, qint64 &count, QString &error)
{
    QSqlQuery query(database);
    if (!query.exec(QStringLiteral("SELECT count(*) FROM %1").arg(table)) || !query.next()) {
        error = QStringLiteral("Cannot read the %1 table: %2").arg(table, query.lastError().text());
        return false;
    }
    count = query.value(0).toLongLong();
    return true;
}
}

bool inspectLegacyProject(const QString &directory,
                          LegacyProjectSummary &summary,
                          QString &errorMessage)
{
    const QDir projectDir(directory);
    const QFileInfo manifestInfo(projectDir.filePath(QStringLiteral("project.json")));
    const QFileInfo databaseInfo(projectDir.filePath(QStringLiteral("project.sqlite")));

    if (!manifestInfo.isFile() || !databaseInfo.isFile()) {
        errorMessage = QStringLiteral(
            "This folder is not a BioLab Studio project: project.json or project.sqlite is missing.");
        return false;
    }

    QFile manifest(manifestInfo.filePath());
    if (!manifest.open(QIODevice::ReadOnly)) {
        errorMessage = QStringLiteral("Cannot read project.json: %1").arg(manifest.errorString());
        return false;
    }

    QJsonParseError parseError;
    const QJsonDocument document = QJsonDocument::fromJson(manifest.readAll(), &parseError);
    manifest.close();
    if (parseError.error != QJsonParseError::NoError || !document.isObject()) {
        errorMessage = QStringLiteral("project.json is not a valid JSON object.");
        return false;
    }

    LegacyProjectSummary candidate;
    const QJsonObject metadata = document.object();
    candidate.directory = projectDir.absolutePath();
    candidate.name = metadata.value(QStringLiteral("name")).toString(projectDir.dirName());
    candidate.organism = metadata.value(QStringLiteral("organism")).toString();
    candidate.description = metadata.value(QStringLiteral("description")).toString();
    candidate.objective = metadata.value(QStringLiteral("objective")).toString();

    const QString connectionName =
        QStringLiteral("biolab-project-reader-")
        + QUuid::createUuid().toString(QUuid::WithoutBraces);
    QString databaseError;
    bool databaseOk = false;

    {
        QSqlDatabase database = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), connectionName);
        database.setDatabaseName(databaseInfo.filePath());
        database.setConnectOptions(QStringLiteral("QSQLITE_OPEN_READONLY"));

        if (!database.open()) {
            databaseError = QStringLiteral("Cannot open project.sqlite read-only: %1")
                                .arg(database.lastError().text());
        } else {
            const QStringList tables = database.tables(QSql::Tables);
            if (!tables.contains(QStringLiteral("sequences"))
                || !tables.contains(QStringLiteral("analyses"))) {
                databaseError = QStringLiteral(
                    "The project database is missing required sequences or analyses tables.");
            } else if (!rowCount(database, QStringLiteral("sequences"),
                                 candidate.sequenceCount, databaseError)
                       || !rowCount(database, QStringLiteral("analyses"),
                                    candidate.analysisCount, databaseError)) {
                // rowCount sets the precise error.
            } else {
                if (tables.contains(QStringLiteral("sources"))
                    && !rowCount(database, QStringLiteral("sources"),
                                 candidate.sourceCount, databaseError)) {
                    // rowCount sets the precise error.
                } else {
                    databaseOk = true;
                }
            }
            database.close();
        }
    }

    QSqlDatabase::removeDatabase(connectionName);
    if (!databaseOk) {
        errorMessage = databaseError;
        return false;
    }

    summary = candidate;
    errorMessage.clear();
    return true;
}
