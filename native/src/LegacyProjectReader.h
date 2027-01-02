#pragma once

#include <QString>

struct LegacyProjectSummary
{
    QString directory;
    QString name;
    QString organism;
    QString description;
    QString objective;
    qint64 sequenceCount {0};
    qint64 analysisCount {0};
    qint64 sourceCount {0};
};

bool inspectLegacyProject(const QString &directory,
                          LegacyProjectSummary &summary,
                          QString &errorMessage);
