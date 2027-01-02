#include "../src/LegacyProjectReader.h"
#include "../src/ProjectWriter.h"

#include <QCryptographicHash>
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSqlDatabase>
#include <QSqlQuery>
#include <QTemporaryDir>
#include <QtTest>

class LegacyProjectReaderTest final : public QObject
{
    Q_OBJECT

private:
    static QByteArray sha256(const QString &path)
    {
        QFile file(path);
        if (!file.open(QIODevice::ReadOnly))
            return {};
        return QCryptographicHash::hash(file.readAll(), QCryptographicHash::Sha256);
    }

    static bool createProjectFixture(const QString &directory)
    {
        QDir().mkpath(directory);
        QFile manifest(directory + QStringLiteral("/project.json"));
        if (!manifest.open(QIODevice::WriteOnly))
            return false;
        manifest.write(QJsonDocument(QJsonObject {
            {QStringLiteral("name"), QStringLiteral("Legacy example")},
            {QStringLiteral("organism"), QStringLiteral("Homo sapiens")},
            {QStringLiteral("description"), QStringLiteral("Fixture")},
            {QStringLiteral("objective"), QStringLiteral("Read-only check")}
        }).toJson(QJsonDocument::Indented));
        manifest.close();

        const QString connectionName = QStringLiteral("legacy-project-fixture");
        {
            QSqlDatabase database = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), connectionName);
            database.setDatabaseName(directory + QStringLiteral("/project.sqlite"));
            if (!database.open())
                return false;
            QSqlQuery query(database);
            const bool ok =
                query.exec(QStringLiteral(
                    "CREATE TABLE sequences (id INTEGER PRIMARY KEY, identifier TEXT)"))
                && query.exec(QStringLiteral(
                    "CREATE TABLE analyses (id INTEGER PRIMARY KEY, kind TEXT)"))
                && query.exec(QStringLiteral(
                    "CREATE TABLE sources (id INTEGER PRIMARY KEY, source_file TEXT)"))
                && query.exec(QStringLiteral(
                    "INSERT INTO sequences(identifier) VALUES ('seq-a'), ('seq-b')"))
                && query.exec(QStringLiteral(
                    "INSERT INTO analyses(kind) VALUES ('gc-summary')"))
                && query.exec(QStringLiteral(
                    "INSERT INTO sources(source_file) VALUES ('input/sequences/sample.fa')"));
            database.close();
            if (!ok)
                return false;
        }
        QSqlDatabase::removeDatabase(connectionName);
        return true;
    }

private slots:
    void createsAProjectTheReaderCanOpen()
    {
        QTemporaryDir temporary;
        QVERIFY(temporary.isValid());
        const QString directory = temporary.path() + QStringLiteral("/New project");

        QString error;
        QVERIFY2(createProjectOnDisk(directory,
                                     {QStringLiteral("TP53 variants"), QStringLiteral("Homo sapiens"),
                                      QStringLiteral("Description"), QStringLiteral("Objective")},
                                     error),
                 qPrintable(error));

        LegacyProjectSummary summary;
        QVERIFY2(inspectLegacyProject(directory, summary, error), qPrintable(error));
        QCOMPARE(summary.name, QStringLiteral("TP53 variants"));
        QCOMPARE(summary.organism, QStringLiteral("Homo sapiens"));
        QCOMPARE(summary.description, QStringLiteral("Description"));
        QCOMPARE(summary.objective, QStringLiteral("Objective"));
        QCOMPARE(summary.sequenceCount, qint64(0));
        QCOMPARE(summary.analysisCount, qint64(0));
        QCOMPARE(summary.sourceCount, qint64(0));
        QVERIFY(QFileInfo(directory + QStringLiteral("/input/sequences")).isDir());
    }

    void neverWritesIntoAFolderThatHasContents()
    {
        QTemporaryDir temporary;
        QVERIFY(temporary.isValid());
        const QString directory = temporary.path() + QStringLiteral("/project");
        QVERIFY(createProjectFixture(directory));
        const QByteArray manifest = sha256(directory + QStringLiteral("/project.json"));
        const QByteArray database = sha256(directory + QStringLiteral("/project.sqlite"));

        QString error;
        QVERIFY(!createProjectOnDisk(directory, {QStringLiteral("Other"), {}, {}, {}}, error));
        QVERIFY(!error.isEmpty());
        QCOMPARE(sha256(directory + QStringLiteral("/project.json")), manifest);
        QCOMPARE(sha256(directory + QStringLiteral("/project.sqlite")), database);
    }

    void makesSafeFolderNames()
    {
        QCOMPARE(projectFolderName(QStringLiteral("  TP53  study ")), QStringLiteral("TP53 study"));
        QCOMPARE(projectFolderName(QStringLiteral("a/b:c")), QStringLiteral("a-b-c"));
        QCOMPARE(projectFolderName(QStringLiteral("../escape")), QStringLiteral("-escape"));
        QCOMPARE(projectFolderName(QStringLiteral("...")), QString());
    }

    void makesFolderNamesWindowsAccepts()
    {
        QCOMPARE(projectFolderName(QStringLiteral("notes. .")), QStringLiteral("notes"));
        QCOMPARE(projectFolderName(QStringLiteral("aux")), QStringLiteral("_aux"));
        QCOMPARE(projectFolderName(QStringLiteral("COM1.data")), QStringLiteral("_COM1.data"));
        QCOMPARE(projectFolderName(QStringLiteral("Auxin")), QStringLiteral("Auxin"));

        // Shortening the name must not leave a space at the end.
        const QString start(99, QLatin1Char('a'));
        QCOMPARE(projectFolderName(start + QStringLiteral(" b")), start);
    }

    void readsLegacyProjectWithoutChangingItsDatabase()
    {
        QTemporaryDir temporary;
        QVERIFY(temporary.isValid());
        const QString directory = temporary.path() + QStringLiteral("/project");
        QVERIFY(createProjectFixture(directory));

        const QString databasePath = directory + QStringLiteral("/project.sqlite");
        const QByteArray before = sha256(databasePath);

        LegacyProjectSummary summary;
        QString error;
        QVERIFY2(inspectLegacyProject(directory, summary, error), qPrintable(error));

        QCOMPARE(summary.name, QStringLiteral("Legacy example"));
        QCOMPARE(summary.organism, QStringLiteral("Homo sapiens"));
        QCOMPARE(summary.sequenceCount, qint64(2));
        QCOMPARE(summary.analysisCount, qint64(1));
        QCOMPARE(summary.sourceCount, qint64(1));
        QCOMPARE(sha256(databasePath), before);
    }

    void rejectsIncompleteProjectWithoutCreatingFiles()
    {
        QTemporaryDir temporary;
        QVERIFY(temporary.isValid());
        const QString directory = temporary.path() + QStringLiteral("/not-a-project");
        QVERIFY(QDir().mkpath(directory));

        LegacyProjectSummary summary;
        QString error;
        QVERIFY(!inspectLegacyProject(directory, summary, error));
        QVERIFY(!error.isEmpty());
        QVERIFY(QDir(directory).entryList(QDir::AllEntries | QDir::NoDotAndDotDot).isEmpty());
    }
};

QTEST_GUILESS_MAIN(LegacyProjectReaderTest)
#include "tst_LegacyProjectReader.moc"
