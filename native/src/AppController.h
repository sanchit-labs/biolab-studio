#pragma once

#include "LegacyProjectReader.h"

#include <QObject>
#include <QSettings>
#include <QString>
#include <QStringList>
#include <QUrl>
#include <QVariantList>

class AppController final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString currentSection READ currentSection NOTIFY currentSectionChanged)
    Q_PROPERTY(QString sectionDescription READ sectionDescription NOTIFY currentSectionChanged)
    Q_PROPERTY(QString projectStatus READ projectStatus NOTIFY projectChanged)
    Q_PROPERTY(QStringList sections READ sections CONSTANT)
    Q_PROPERTY(bool isProjectOpen READ isProjectOpen NOTIFY projectChanged)
    Q_PROPERTY(QString projectName READ projectName NOTIFY projectChanged)
    Q_PROPERTY(QString projectOrganism READ projectOrganism NOTIFY projectChanged)
    Q_PROPERTY(QString projectDescription READ projectDescription NOTIFY projectChanged)
    Q_PROPERTY(QString projectObjective READ projectObjective NOTIFY projectChanged)
    Q_PROPERTY(QString projectDirectory READ projectDirectory NOTIFY projectChanged)
    Q_PROPERTY(qint64 projectSequenceCount READ projectSequenceCount NOTIFY projectChanged)
    Q_PROPERTY(qint64 projectAnalysisCount READ projectAnalysisCount NOTIFY projectChanged)
    Q_PROPERTY(qint64 projectSourceCount READ projectSourceCount NOTIFY projectChanged)
    Q_PROPERTY(QString projectError READ projectError NOTIFY projectChanged)
    Q_PROPERTY(QVariantList recentProjects READ recentProjects NOTIFY projectChanged)
    Q_PROPERTY(QVariantList recentActivity READ recentActivity NOTIFY activityChanged)

public:
    explicit AppController(QObject *parent = nullptr);

    QString currentSection() const;
    QString sectionDescription() const;
    QString projectStatus() const;
    QStringList sections() const;
    bool isProjectOpen() const;
    QString projectName() const;
    QString projectOrganism() const;
    QString projectDescription() const;
    QString projectObjective() const;
    QString projectDirectory() const;
    qint64 projectSequenceCount() const;
    qint64 projectAnalysisCount() const;
    qint64 projectSourceCount() const;
    QString projectError() const;
    QVariantList recentProjects() const;
    QVariantList recentActivity() const;

    Q_INVOKABLE void navigate(const QString &section);
    Q_INVOKABLE bool openProject(const QString &directory);

    // Creates a project folder inside parentDirectory and opens it.
    // Returns an empty string on success, otherwise the reason it failed.
    Q_INVOKABLE QString createProject(const QString &parentDirectory,
                                      const QString &name,
                                      const QString &organism,
                                      const QString &description,
                                      const QString &objective);
    Q_INVOKABLE void clearRecentProjects();

    // Keeps a short list of things the user actually did (imports, analyses,
    // opened papers) for the Overview page. kind is "sequence", "analysis" or
    // "paper"; section is where clicking the entry leads.
    Q_INVOKABLE void recordActivity(const QString &kind, const QString &title,
                                    const QString &detail, const QString &section);
    Q_INVOKABLE void clearRecentActivity();

    // QML file dialogs return file:// URLs; the services here take paths.
    Q_INVOKABLE QString localPath(const QUrl &url) const;
    Q_INVOKABLE QUrl documentsFolder() const;

    // Shows the folder in Finder, File Explorer or the desktop's file manager.
    Q_INVOKABLE bool openFolder(const QString &directory) const;
    Q_INVOKABLE void copyText(const QString &text) const;

signals:
    void currentSectionChanged();
    void projectChanged();
    void activityChanged();

private:
    void rememberProject(const LegacyProjectSummary &project);

    QSettings m_settings;
    QString m_currentSection {QStringLiteral("Overview")};
    const QStringList m_sections {
        QStringLiteral("Overview"),
        QStringLiteral("Research Projects"),
        QStringLiteral("Sequence Explorer"),
        QStringLiteral("Database Explorer"),
        QStringLiteral("Sequence Analysis"),
        QStringLiteral("Literature Research"),
        QStringLiteral("Paper Reader"),
        QStringLiteral("Settings")
    };
    LegacyProjectSummary m_project;
    QString m_projectError;
    bool m_projectOpen {false};
};
