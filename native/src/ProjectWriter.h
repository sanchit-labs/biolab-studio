#pragma once

#include <QString>

struct NewProjectDetails
{
    QString name;
    QString organism;
    QString description;
    QString objective;
};

// Creates a new, empty project on disk in the existing BioLab Studio layout:
// project.json, project.sqlite (sequences, analyses, sources) and the standard
// input/output folders. Refuses to write into a folder that already holds
// anything, so an existing project can never be overwritten.
bool createProjectOnDisk(const QString &directory,
                         const NewProjectDetails &details,
                         QString &errorMessage);

// Turns a project name into a folder name that is safe on macOS and Windows.
QString projectFolderName(const QString &name);
