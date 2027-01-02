#include "../src/AccessionValidator.h"
#include "../src/ProjectLibrary.h"

#include <algorithm>

#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSqlDatabase>
#include <QSqlQuery>
#include <QTemporaryDir>
#include <QtTest>

class ProjectLibraryTest final : public QObject
{
    Q_OBJECT

private:
    static bool createProjectFixture(const QString &directory)
    {
        QDir().mkpath(directory);
        QFile manifest(directory + QStringLiteral("/project.json"));
        if (!manifest.open(QIODevice::WriteOnly))
            return false;
        manifest.write(QJsonDocument(QJsonObject {
            {QStringLiteral("name"), QStringLiteral("Fixture project")},
        }).toJson(QJsonDocument::Indented));
        manifest.close();

        const QString connectionName = QStringLiteral("project-library-fixture");
        {
            QSqlDatabase database = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), connectionName);
            database.setDatabaseName(directory + QStringLiteral("/project.sqlite"));
            if (!database.open())
                return false;
            QSqlQuery query(database);
            const bool ok =
                query.exec(QStringLiteral("CREATE TABLE sequences (id INTEGER PRIMARY KEY, identifier TEXT)"))
                && query.exec(QStringLiteral("INSERT INTO sequences(identifier) VALUES ('seq-a')"));
            database.close();
            if (!ok)
                return false;
        }
        QSqlDatabase::removeDatabase(connectionName);
        return true;
    }

private slots:
    void accessionValidatorAcceptsKnownFormats()
    {
        using namespace AccessionValidator;

        Database db;
        QVERIFY(parseDatabaseName(QStringLiteral("ncbi"), db));
        QCOMPARE(db, Database::Ncbi);
        QVERIFY(isValidAccession(QStringLiteral("NM_000546.6"), Database::Ncbi));
        QVERIFY(isValidAccession(QStringLiteral("U12345"), Database::Ncbi));
        QVERIFY(!isValidAccession(QStringLiteral("not-an-accession"), Database::Ncbi));

        QVERIFY(isValidAccession(QStringLiteral("AB123456"), Database::Ena));
        QVERIFY(!isValidAccession(QStringLiteral("NM_000546.6"), Database::Ena));

        QVERIFY(isValidAccession(QStringLiteral("JXYZ01000001"), Database::Ddbj));

        QVERIFY(isValidAccession(QStringLiteral("P69905"), Database::UniProt));
        QVERIFY(!isValidAccession(QStringLiteral("123456"), Database::UniProt));

        QVERIFY(!parseDatabaseName(QStringLiteral("not-a-database"), db));
    }

    void accessionValidatorBuildsCanonicalUrlsOnlyForValidAccessions()
    {
        using namespace AccessionValidator;

        QCOMPARE(canonicalUrl(QStringLiteral("NM_000546.6"), Database::Ncbi),
                 QStringLiteral("https://www.ncbi.nlm.nih.gov/nuccore/NM_000546.6"));
        QCOMPARE(canonicalUrl(QStringLiteral("AB123456"), Database::Ena),
                 QStringLiteral("https://www.ebi.ac.uk/ena/browser/view/AB123456"));
        QCOMPARE(canonicalUrl(QStringLiteral("AB123456"), Database::Ddbj),
                 QStringLiteral("https://ddbj.nig.ac.jp/get-entry/AB123456"));
        QCOMPARE(canonicalUrl(QStringLiteral("P69905"), Database::UniProt),
                 QStringLiteral("https://www.uniprot.org/uniprotkb/P69905"));
        QVERIFY(canonicalUrl(QStringLiteral("garbage"), Database::Ncbi).isEmpty());
    }

    void opensProjectAndMigratesSchemaExactlyOnce()
    {
        QTemporaryDir temporary;
        QVERIFY(temporary.isValid());
        const QString directory = temporary.path() + QStringLiteral("/project");
        QVERIFY(createProjectFixture(directory));

        QVERIFY(!QFile::exists(directory + QStringLiteral("/project.sqlite.bak")));

        ProjectLibrary library;
        QVERIFY2(library.openProject(directory), qPrintable(library.lastError()));

        const QStringList afterFirstOpen = QDir(directory).entryList(QDir::Files);
        const bool hasBackupAfterFirstOpen =
            std::any_of(afterFirstOpen.cbegin(), afterFirstOpen.cend(), [](const QString &name) {
                return name.startsWith(QStringLiteral("project.sqlite.bak-"));
            });
        QVERIFY(hasBackupAfterFirstOpen);

        library.closeProject();

        // Re-opening an already-migrated project must not create a second backup.
        ProjectLibrary library2;
        QVERIFY2(library2.openProject(directory), qPrintable(library2.lastError()));
        const QStringList afterSecondOpen = QDir(directory).entryList(QDir::Files);
        const qint64 backupCount =
            std::count_if(afterSecondOpen.cbegin(), afterSecondOpen.cend(), [](const QString &name) {
                return name.startsWith(QStringLiteral("project.sqlite.bak-"));
            });
        QCOMPARE(backupCount, qint64(1));
        library2.closeProject();
    }

    void refusesToOpenANonProjectDirectory()
    {
        QTemporaryDir temporary;
        QVERIFY(temporary.isValid());
        const QString directory = temporary.path() + QStringLiteral("/not-a-project");
        QVERIFY(QDir().mkpath(directory));

        ProjectLibrary library;
        QVERIFY(!library.openProject(directory));
        QVERIFY(!library.lastError().isEmpty());
    }

    void importsDocumentsWithDedupByHash()
    {
        QTemporaryDir temporary;
        QVERIFY(temporary.isValid());
        const QString directory = temporary.path() + QStringLiteral("/project");
        QVERIFY(createProjectFixture(directory));

        const QString pdfPath = temporary.path() + QStringLiteral("/sample.pdf");
        QFile pdf(pdfPath);
        QVERIFY(pdf.open(QIODevice::WriteOnly));
        pdf.write("%PDF-1.4\nfixture content\n%%EOF");
        pdf.close();

        ProjectLibrary library;
        QVERIFY2(library.openProject(directory), qPrintable(library.lastError()));

        const QJsonObject imported = library.importDocument(pdfPath, QStringLiteral("Sample paper"));
        QVERIFY2(!imported.contains(QStringLiteral("error")), qPrintable(imported.value(QStringLiteral("error")).toString()));
        QCOMPARE(imported.value(QStringLiteral("title")).toString(), QStringLiteral("Sample paper"));

        const qint64 firstId = imported.value(QStringLiteral("id")).toVariant().toLongLong();

        // Importing the same file again should dedupe by hash and not duplicate the stored copy.
        const QJsonObject importedAgain = library.importDocument(pdfPath, QStringLiteral("Sample paper (again)"));
        QVERIFY(!importedAgain.contains(QStringLiteral("error")));

        const QJsonArray documents = library.listDocuments();
        QCOMPARE(documents.size(), 2);

        QVERIFY(library.deleteDocument(firstId));
        QCOMPARE(library.listDocuments().size(), 1);

        library.closeProject();
    }

    void notesAndCitationsSupportBasicCrud()
    {
        QTemporaryDir temporary;
        QVERIFY(temporary.isValid());
        const QString directory = temporary.path() + QStringLiteral("/project");
        QVERIFY(createProjectFixture(directory));

        ProjectLibrary library;
        QVERIFY2(library.openProject(directory), qPrintable(library.lastError()));

        const qint64 noteId = library.addNote(QStringLiteral("project"), QString(), QStringLiteral("First note"));
        QVERIFY(noteId > 0);
        QCOMPARE(library.listNotes(QStringLiteral("project"), QString()).size(), 1);
        QVERIFY(library.updateNote(noteId, QStringLiteral("Updated note")));
        QCOMPARE(library.listNotes(QStringLiteral("project"), QString())
                     .first().toObject().value(QStringLiteral("body")).toString(),
                 QStringLiteral("Updated note"));
        QVERIFY(library.deleteNote(noteId));
        QCOMPARE(library.listNotes(QStringLiteral("project"), QString()).size(), 0);

        QJsonObject citation;
        citation["title"] = QStringLiteral("A paper about things");
        citation["year"] = 2021;
        citation["accession"] = QStringLiteral("NM_000546.6");
        const qint64 citationId = library.addCitation(citation);
        QVERIFY(citationId > 0);
        QCOMPARE(library.listCitations().size(), 1);
        QVERIFY(library.deleteCitation(citationId));
        QCOMPARE(library.listCitations().size(), 0);

        library.closeProject();
    }

    void validatesAccessionLinksThroughTheLibrary()
    {
        QTemporaryDir temporary;
        QVERIFY(temporary.isValid());
        const QString directory = temporary.path() + QStringLiteral("/project");
        QVERIFY(createProjectFixture(directory));

        ProjectLibrary library;
        QVERIFY2(library.openProject(directory), qPrintable(library.lastError()));

        const QJsonObject valid = library.validateAccessionLink(QStringLiteral("NM_000546.6"), QStringLiteral("NCBI"));
        QVERIFY(valid.value(QStringLiteral("valid")).toBool());
        QVERIFY(!valid.value(QStringLiteral("url")).toString().isEmpty());

        const QJsonObject invalid = library.validateAccessionLink(QStringLiteral("garbage"), QStringLiteral("NCBI"));
        QVERIFY(!invalid.value(QStringLiteral("valid")).toBool());
        QVERIFY(invalid.value(QStringLiteral("url")).toString().isEmpty());

        const QJsonObject unknownDatabase = library.validateAccessionLink(QStringLiteral("NM_000546.6"), QStringLiteral("not-a-database"));
        QVERIFY(!unknownDatabase.value(QStringLiteral("valid")).toBool());

        library.closeProject();
    }
};

QTEST_GUILESS_MAIN(ProjectLibraryTest)
#include "tst_ProjectLibrary.moc"
