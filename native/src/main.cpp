#include "AppController.h"
#include "NetworkStatusMonitor.h"
#include "ThemeController.h"
#include "DatabaseExplorer.h"
#include "LiteratureSearch.h"
#include "EnaClient.h"
#include "DdbjClient.h"
#include "UniProtClient.h"
#include "NcbiClient.h"
#include "SequenceAnalyzer.h"
#include "ProjectLibrary.h"

#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("BioLab Studio"));
    app.setApplicationVersion(QStringLiteral("0.2.0"));
    app.setOrganizationName(QStringLiteral("BioLab Studio"));

    QQuickStyle::setStyle(QStringLiteral("Basic"));

    AppController controller;
    NetworkStatusMonitor networkStatusMonitor;
    ThemeController themeController;
    DatabaseExplorer databaseExplorer;
    LiteratureSearch literatureSearch;
    EnaClient enaClient;
    DdbjClient ddbjClient;
    UniProtClient uniProtClient;
    NcbiClient ncbiClient;
    SequenceAnalyzer sequenceAnalyzer;
    ProjectLibrary projectLibrary;

    QQmlApplicationEngine engine;
    QQmlContext *context = engine.rootContext();
    context->setContextProperty(QStringLiteral("appController"), &controller);
    context->setContextProperty(QStringLiteral("networkStatusMonitor"), &networkStatusMonitor);
    context->setContextProperty(QStringLiteral("themeController"), &themeController);
    context->setContextProperty(QStringLiteral("databaseExplorer"), &databaseExplorer);
    context->setContextProperty(QStringLiteral("literatureSearch"), &literatureSearch);
    context->setContextProperty(QStringLiteral("enaClient"), &enaClient);
    context->setContextProperty(QStringLiteral("ddbjClient"), &ddbjClient);
    context->setContextProperty(QStringLiteral("uniProtClient"), &uniProtClient);
    context->setContextProperty(QStringLiteral("ncbiClient"), &ncbiClient);
    context->setContextProperty(QStringLiteral("sequenceAnalyzer"), &sequenceAnalyzer);
    context->setContextProperty(QStringLiteral("projectLibrary"), &projectLibrary);

    engine.loadFromModule(QStringLiteral("BioLabStudio"), QStringLiteral("Main"));

    if (engine.rootObjects().isEmpty())
        return 1;

    return app.exec();
}
