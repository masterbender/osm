/**
 *  OSM
 *  Copyright (C) 2018  Pavel Smokotnin

 *  This program is free software: you can redistribute it and/or modify
 *  it under the terms of the GNU General Public License as published by
 *  the Free Software Foundation, either version 3 of the License, or
 *  (at your option) any later version.

 *  This program is distributed in the hope that it will be useful,
 *  but WITHOUT ANY WARRANTY; without even the implied warranty of
 *  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *  GNU General Public License for more details.

 *  You should have received a copy of the GNU General Public License
 *  along with this program.  If not, see <http://www.gnu.org/licenses/>.
 */
#include <QApplication>
#include <QQmlApplicationEngine>
#include <QtQuick/QQuickView>
#include <QQuickStyle>
#include <QQmlContext>
#include <QDebug>
#include <QFont>
#include <QFontDatabase>
#include "inputprobe.h"
#include "common/settings.h"
#include "common/logger.h"
#include "common/notifier.h"
#include "src/generator/generator.h"
#include "src/targettrace.h"
#include "src/source/union.h"
#include "src/source/standardline.h"
#include "src/model/sourcemodel.h"
#include "src/sourcelist.h"
#include "src/shared/sourcelist_shared.h"
#include "src/source/group.h"
#include "src/chart/variablechart.h"
#include "src/source/measurement.h"

#include "audio/client.h"
#include "audio/devicemodel.h"
#include "common/appearance.h"
#include "common/autosaver.h"
#include "common/cpuload.h"
#include "filesystem/dialog.h"
#include "remote/server.h"
#include "remote/remoteclient.h"
#include "chart/meterplot.h"

#ifdef GRAPH_METAL
#include "src/chart/metal/seriesnode.h"
#endif

#ifndef APP_GIT_VERSION
#define APP_GIT_VERSION "unknow"
#endif

int main(int argc, char *argv[])
{
    qInstallMessageHandler(logger::messageHandler);

#ifdef GRAPH_METAL
    QQuickWindow::setSceneGraphBackend(Chart::SeriesNode::chooseRhi());
#elif defined(GRAPH_OPENGL)
    // Qt 6 picks Metal/Direct3D/Vulkan by default; the plot renderers are OpenGL (QQuickFramebufferObject)
    QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL);
    QCoreApplication::setAttribute(Qt::AA_UseDesktopOpenGL);
    QQuickWindow::setTextRenderType(QQuickWindow::NativeTextRendering);
#ifdef Q_OS_MACOS
    QSurfaceFormat surfaceFormat;
    surfaceFormat.setMajorVersion(3);
    surfaceFormat.setMinorVersion(3);
    surfaceFormat.setProfile(QSurfaceFormat::CoreProfile);
    QSurfaceFormat::setDefaultFormat(surfaceFormat);
#endif
#endif

    QApplication app(argc, argv);
    QQuickStyle::setStyle("Material");
    // bundled fonts (SIL OFL, see fonts/*/OFL.txt): Inter for the UI, JetBrains Mono for numbers
    for (const auto &file : {"Inter/Inter-Regular.ttf", "Inter/Inter-Italic.ttf", "Inter/Inter-Medium.ttf",
                             "Inter/Inter-SemiBold.ttf", "Inter/Inter-Bold.ttf",
                             "JetBrainsMono/JetBrainsMono-Regular.ttf", "JetBrainsMono/JetBrainsMono-Bold.ttf",
                             "osm.ttf"
                            }) {
        if (QFontDatabase::addApplicationFont(QStringLiteral(":/fonts/") + file) < 0) {
            qWarning() << "could not load font" << file;
        }
    }
    // plain QtQuick Text items use the application font; controls take it from the window
    QFont uiFont = app.font();
    uiFont.setFamily(QStringLiteral("Inter"));
    app.setFont(uiFont);
    QCoreApplication::setApplicationName("OpenSoundMeter");
    QCoreApplication::setApplicationVersion(APP_GIT_VERSION);
    QCoreApplication::setOrganizationName("opensoundmeter");
    QCoreApplication::setOrganizationDomain("opensoundmeter.com");

    Settings settings;
    Appearance appearence(&settings);
    audio::Client::getInstance();
    auto generator = std::make_shared<Generator>(settings.getGroup("generator"));
    Shared::SourceList sourceList = std::make_shared<SourceList>();
    AutoSaver autoSaver(settings.getGroup("autosaver"), sourceList);
    auto t = new TargetTrace(settings.getGroup("targettrace"));
    auto notifier = Notifier::getInstance();

    auto client = remote::Client(settings.getGroup("apiClient"));
    client.setSourceList(sourceList);
    auto server = remote::Server(generator);
    server.setSourceList(sourceList);

    qmlRegisterSingletonType(QUrl(QStringLiteral("qrc:/Theme.qml")), "Theme", 1, 0, "Theme");
    qmlRegisterType<audio::DeviceModel>("Audio", 1, 0, "DeviceModel");
    qmlRegisterType<InputProbe>("Audio", 1, 0, "InputProbe");
    qmlRegisterType<CpuLoad>("Audio", 1, 0, "CpuLoad");
    qmlRegisterType<Chart::VariableChart>("OpenSoundMeter", 1, 0, "VariableChart");
    qmlRegisterUncreatableMetaObject(Filter::staticMetaObject, "Measurement", 1, 0, "FilterFrequency",
                                     "Error: only enums");
    qmlRegisterType<Measurement>("Measurement", 1, 0, "Measurement");
    qmlRegisterType<Union>("OpenSoundMeter", 1, 0, "UnionSource");
    qmlRegisterType<Stored>("Stored", 1, 0, "Stored");
    qmlRegisterType<StandardLine>("StandardLine", 1, 0, "StandardLine");
    qmlRegisterType<SourceModel>("SourceModel", 1, 0, "SourceModel");
    qmlRegisterUncreatableType<SourceList>("SourceModel", 1, 0, "SourceList",
                                           QStringLiteral("SourceList should not be created in QML"));
    qmlRegisterUncreatableType<Shared::Source>("OpenSoundMeter", 1, 0, "sourceShared",
                                               QStringLiteral("SourceShared should not be created in QML"));
    qmlRegisterType<Settings>("Settings", 1, 0, "Settings");
    qmlRegisterType<Appearance>("OpenSoundMeter", 1, 0, "Appearance");
    qmlRegisterType<Notifier>("OpenSoundMeter", 1, 0, "Notifier");
    qmlRegisterType<Chart::MeterPlot>("OpenSoundMeter", 1, 0, "MeterPlot");
    qmlRegisterType<Source::Group>("OpenSoundMeter", 1, 0, "SourceGroup");
#ifdef Q_OS_IOS
    //replace for QQuickControls2 FileDialog:
    qmlRegisterUncreatableMetaObject(filesystem::staticMetaObject, "OpenSoundMeter", 1, 0, "Filesystem",
                                     "Access to enums & flags only");
    qmlRegisterType<filesystem::Dialog>("OpenSoundMeter", 1, 0, "FileDialog");
#endif
    QQmlApplicationEngine engine;

    engine.rootContext()->setContextProperty("appVersion", QString(APP_GIT_VERSION));
    engine.rootContext()->setContextProperty("applicationSettings", &settings);
    engine.rootContext()->setContextProperty("applicationAppearance", &appearence);
    engine.rootContext()->setContextProperty("sourceList", sourceList.get());
    engine.rootContext()->setContextProperty("generatorModel", generator.get());
    engine.rootContext()->setContextProperty("targetTraceModel", t);
    engine.rootContext()->setContextProperty("notifier", notifier);

    engine.rootContext()->setContextProperty("autoSaver", &autoSaver);

    engine.rootContext()->setContextProperty("remoteServer", &server);
    engine.rootContext()->setContextProperty("remoteClient", &client);
    engine.load(QUrl(QStringLiteral("qrc:/main.qml")));

    if (engine.rootObjects().isEmpty())
        return -1;

    return QApplication::exec();
}
