#include "ProjectWriter.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QDir>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QSaveFile>
#include <QSqlDatabase>
#include <QSqlError>
#include <QSqlQuery>
#include <QUuid>

namespace {
// Column definitions match the projects written by earlier BioLab Studio
// releases, so either application can open what this one creates.
const char *const kSchema[] = {
    "CREATE TABLE sequences ("
    " id INTEGER PRIMARY KEY, identifier TEXT NOT NULL, description TEXT NOT NULL,"
    " sequence TEXT NOT NULL, molecule_type TEXT NOT NULL, source_file TEXT NOT NULL,"
    " qualities_json TEXT, imported_at TEXT NOT NULL)",
    "CREATE TABLE analyses ("
    " id INTEGER PRIMARY KEY, kind TEXT NOT NULL, input_json TEXT NOT NULL,"
    " parameters_json TEXT NOT NULL, result_json TEXT NOT NULL, created_at TEXT NOT NULL)",
    "CREATE TABLE sources ("
    " id INTEGER PRIMARY KEY, source_file TEXT NOT NULL, sha256 TEXT NOT NULL,"
    " imported_at TEXT NOT NULL, record_count INTEGER NOT NULL)"
};

const char *const kFolders[] = {
    "input/sequences", "input/datasets", "processed", "results", "figures", "reports"
};

bool createDatabase(const QString &path, QString &errorMessage)
{
    const QString connectionName =
        QStringLiteral("biolab-project-writer-") + QUuid::createUuid().toString(QUuid::WithoutBraces);
    bool ok = false;
    {
        QSqlDatabase database = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), connectionName);
        database.setDatabaseName(path);
        if (!database.open()) {
            errorMessage = QStringLiteral("Cannot create project.sqlite: %1").arg(database.lastError().text());
        } else {
            QSqlQuery query(database);
            ok = true;
            for (const char *statement : kSchema) {
                if (!query.exec(QString::fromLatin1(statement))) {
                    errorMessage = QStringLiteral("Cannot set up project.sqlite: %1").arg(query.lastError().text());
                    ok = false;
                    break;
                }
            }
            database.close();
        }
    }
    QSqlDatabase::removeDatabase(connectionName);
    return ok;
}
}

QString projectFolderName(const QString &name)
{
    QString folder = name.simplified();
    folder.replace(QRegularExpression(QStringLiteral("[\\\\/:*?\"<>|\\x00-\\x1f]")), QStringLiteral("-"));
    while (folder.startsWith(QLatin1Char('.')))
        folder.remove(0, 1);
    folder.truncate(100);
    while (folder.endsWith(QLatin1Char('.')) || folder.endsWith(QLatin1Char(' ')))
        folder.chop(1);

    // Windows keeps these names for devices, with or without an extension.
    static const QRegularExpression reserved(
        QStringLiteral("^(con|prn|aux|nul|com[1-9]|lpt[1-9])(\\..*)?$"),
        QRegularExpression::CaseInsensitiveOption);
    if (reserved.match(folder).hasMatch())
        folder.prepend(QLatin1Char('_'));
    return folder;
}

bool createProjectOnDisk(const QString &directory,
                         const NewProjectDetails &details,
                         QString &errorMessage)
{
    const QFileInfo target(directory);
    if (target.exists() && !target.isDir()) {
        errorMessage = QStringLiteral("A file with this name already exists: %1").arg(directory);
        return false;
    }

    QDir projectDir(directory);
    if (target.exists() && !projectDir.isEmpty(QDir::AllEntries | QDir::Hidden | QDir::NoDotAndDotDot)) {
        errorMessage = QStringLiteral("This folder already exists and is not empty: %1").arg(directory);
        return false;
    }

    if (!QDir().mkpath(directory)) {
        errorMessage = QStringLiteral("Cannot create the project folder: %1").arg(directory);
        return false;
    }
    for (const char *folder : kFolders) {
        if (!projectDir.mkpath(QString::fromLatin1(folder))) {
            errorMessage = QStringLiteral("Cannot create the %1 folder in the project.")
                               .arg(QString::fromLatin1(folder));
            return false;
        }
    }

    if (!createDatabase(projectDir.filePath(QStringLiteral("project.sqlite")), errorMessage))
        return false;

    const QJsonObject manifest {
        {QStringLiteral("name"), details.name.simplified()},
        {QStringLiteral("description"), details.description.trimmed()},
        {QStringLiteral("objective"), details.objective.trimmed()},
        {QStringLiteral("organism"), details.organism.simplified()},
        {QStringLiteral("created_at"), QDateTime::currentDateTimeUtc().toString(Qt::ISODate)},
        {QStringLiteral("app_version"), QCoreApplication::applicationVersion()}
    };
    QSaveFile file(projectDir.filePath(QStringLiteral("project.json")));
    if (!file.open(QIODevice::WriteOnly)
        || file.write(QJsonDocument(manifest).toJson(QJsonDocument::Indented)) < 0
        || !file.commit()) {
        errorMessage = QStringLiteral("Cannot write project.json: %1").arg(file.errorString());
        return false;
    }

    errorMessage.clear();
    return true;
}
