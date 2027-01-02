#include "AppController.h"

#include "ProjectWriter.h"

#include <QClipboard>
#include <QDateTime>
#include <QDesktopServices>
#include <QDir>
#include <QFileInfo>
#include <QGuiApplication>
#include <QStandardPaths>

AppController::AppController(QObject *parent)
    : QObject(parent)
    , m_settings(QStringLiteral("BioLab Studio"), QStringLiteral("BioLabStudioNative"))
{
}

QString AppController::currentSection() const
{
    return m_currentSection;
}

QString AppController::sectionDescription() const
{
    if (m_currentSection == QStringLiteral("Overview")) {
        return QStringLiteral(
            "Your workspace for biological data analysis and research.");
    }
    if (m_currentSection == QStringLiteral("Research Projects")) {
        if (m_projectOpen) {
            return QStringLiteral(
                "Details and record counts read from the open project.");
        }
        return QStringLiteral(
            "Create a project or open an existing one to keep related work together.");
    }
    if (m_currentSection == QStringLiteral("Sequence Explorer")) {
        return QStringLiteral(
            "Import FASTA, FASTQ, GenBank or EMBL records, then browse, filter and inspect them. "
            "Parsing happens on this computer.");
    }
    if (m_currentSection == QStringLiteral("Database Explorer")) {
        return QStringLiteral(
            "Search and retrieve records from NCBI, ENA, DDBJ and UniProt.");
    }
    if (m_currentSection == QStringLiteral("Sequence Analysis")) {
        return QStringLiteral(
            "Translate, find open reading frames, search for motifs and align sequence pairs. "
            "Calculations run on this computer.");
    }
    if (m_currentSection == QStringLiteral("Literature Research")) {
        return QStringLiteral(
            "Search Europe PMC and PubMed, read abstracts and save citations to your project.");
    }
    if (m_currentSection == QStringLiteral("Paper Reader")) {
        return QStringLiteral(
            "Read open-access articles from PubMed Central, and keep PDFs, notes and citations "
            "with your project.");
    }
    if (m_currentSection == QStringLiteral("Settings")) {
        return QStringLiteral(
            "Appearance, motion, connection and version information.");
    }
    return QString();
}

QString AppController::projectStatus() const
{
    if (!m_projectError.isEmpty())
        return QStringLiteral("Could not open project: %1").arg(m_projectError);
    if (!m_projectOpen) {
        return QStringLiteral("No project open");
    }
    return QStringLiteral("%1\n%2 sequence records · %3 analyses · %4 source files")
        .arg(m_project.name)
        .arg(m_project.sequenceCount)
        .arg(m_project.analysisCount)
        .arg(m_project.sourceCount);
}

QStringList AppController::sections() const
{
    return m_sections;
}

bool AppController::isProjectOpen() const
{
    return m_projectOpen;
}

QString AppController::projectName() const
{
    return m_project.name;
}

QString AppController::projectOrganism() const
{
    return m_project.organism;
}

QString AppController::projectDescription() const
{
    return m_project.description;
}

QString AppController::projectObjective() const
{
    return m_project.objective;
}

QString AppController::projectDirectory() const
{
    return m_project.directory;
}

qint64 AppController::projectSequenceCount() const
{
    return m_project.sequenceCount;
}

qint64 AppController::projectAnalysisCount() const
{
    return m_project.analysisCount;
}

qint64 AppController::projectSourceCount() const
{
    return m_project.sourceCount;
}

QString AppController::projectError() const
{
    return m_projectError;
}

void AppController::navigate(const QString &section)
{
    if (!m_sections.contains(section) || section == m_currentSection)
        return;

    m_currentSection = section;
    emit currentSectionChanged();
}

bool AppController::openProject(const QString &directory)
{
    LegacyProjectSummary candidate;
    QString error;
    if (!inspectLegacyProject(directory, candidate, error)) {
        m_projectError = error;
        emit projectChanged();
        return false;
    }

    m_project = candidate;
    m_projectOpen = true;
    m_projectError.clear();
    rememberProject(m_project);
    emit projectChanged();
    emit currentSectionChanged();
    return true;
}

QString AppController::createProject(const QString &parentDirectory,
                                     const QString &name,
                                     const QString &organism,
                                     const QString &description,
                                     const QString &objective)
{
    const QString folder = projectFolderName(name);
    if (folder.isEmpty())
        return QStringLiteral("Enter a project name.");
    if (!QFileInfo(parentDirectory).isDir())
        return QStringLiteral("Choose an existing folder to create the project in.");

    const QString directory = QDir(parentDirectory).filePath(folder);
    QString error;
    if (!createProjectOnDisk(directory, {name, organism, description, objective}, error))
        return error;
    return openProject(directory) ? QString() : m_projectError;
}

QString AppController::localPath(const QUrl &url) const
{
    return url.isLocalFile() ? url.toLocalFile() : url.toString();
}

bool AppController::openFolder(const QString &directory) const
{
    return QFileInfo(directory).isDir()
        && QDesktopServices::openUrl(QUrl::fromLocalFile(directory));
}

QUrl AppController::documentsFolder() const
{
    return QUrl::fromLocalFile(QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation));
}

// ============================================================
// Recently opened projects — name, folder and time of last opening
// ============================================================

QVariantList AppController::recentProjects() const
{
    QVariantList projects;
    for (const QVariant &entry : m_settings.value(QStringLiteral("projects/recent")).toList()) {
        // A project that was moved or deleted is left out rather than shown broken.
        const QString directory = entry.toMap().value(QStringLiteral("directory")).toString();
        if (QFileInfo::exists(QDir(directory).filePath(QStringLiteral("project.json"))))
            projects.append(entry);
    }
    return projects;
}

void AppController::rememberProject(const LegacyProjectSummary &project)
{
    QVariantList projects {QVariantMap {
        {QStringLiteral("name"), project.name},
        {QStringLiteral("directory"), project.directory},
        {QStringLiteral("openedAt"), QDateTime::currentDateTime().toString(Qt::ISODate)}
    }};
    for (const QVariant &entry : m_settings.value(QStringLiteral("projects/recent")).toList()) {
        if (entry.toMap().value(QStringLiteral("directory")).toString() != project.directory)
            projects.append(entry);
    }
    m_settings.setValue(QStringLiteral("projects/recent"), projects.mid(0, 6));
}

void AppController::clearRecentProjects()
{
    m_settings.remove(QStringLiteral("projects/recent"));
    emit projectChanged();
}

// ============================================================
// Recent activity — newest first, kept across launches
// ============================================================

QVariantList AppController::recentActivity() const
{
    return m_settings.value(QStringLiteral("activity/recent")).toList();
}

void AppController::recordActivity(const QString &kind, const QString &title,
                                   const QString &detail, const QString &section)
{
    QVariantList entries {QVariantMap {
        {QStringLiteral("kind"), kind},
        {QStringLiteral("title"), title},
        {QStringLiteral("detail"), detail},
        {QStringLiteral("section"), section},
        {QStringLiteral("at"), QDateTime::currentDateTime().toString(Qt::ISODate)}
    }};
    // Repeating the same thing moves it to the top instead of listing it twice.
    for (const QVariant &entry : recentActivity()) {
        const QVariantMap map = entry.toMap();
        if (map.value(QStringLiteral("kind")).toString() != kind
            || map.value(QStringLiteral("title")).toString() != title)
            entries.append(entry);
    }
    m_settings.setValue(QStringLiteral("activity/recent"), entries.mid(0, 12));
    emit activityChanged();
}

void AppController::clearRecentActivity()
{
    m_settings.remove(QStringLiteral("activity/recent"));
    emit activityChanged();
}

void AppController::copyText(const QString &text) const
{
    QGuiApplication::clipboard()->setText(text);
}
