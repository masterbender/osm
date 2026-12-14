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
import QtQuick 2.7
import QtQuick.Controls 2.15
import QtQuick.Controls.Material 2.1
import QtQuick.Layouts 1.15
import QtQuick.Window 2.2
import QtQuick.Controls 1.4
import QtQuick.Dialogs 1.2
import SourceModel 1.0
import OpenSoundMeter 1.0

import Theme 1.0
import "menu" as Menu
import "workspace" as Workspace

ApplicationWindow {
    id:applicationWindow

    property alias properiesbar: panelOpener
    property alias charts: charts
    property alias dataSourceList : righttab
    property alias message : message
    property alias dialog : dialog
    property alias sideMenu: sideMenu
    property string backgroundColor: Material.backgroundColor
    property string accentColor: Material.accent
    property string foregroundColor: Material.foreground
    /// below this width the inspector shares the row with the plots: the sidebar narrows
    readonly property bool narrowWindow: width < 1280

    visible: true
    flags: Qt.Window
    title: "Open Sound Meter"
    Component.onCompleted: {
        if (applicationAppearance.visibility === Appearance.FullScreen) {
            return ;
        }

        var mainwindowSettings = applicationSettings.getGroup("mainwindow");

        // a size saved by an older version can be below the current minimum
        width   = Math.max(minimumWidth, Number(mainwindowSettings.value("width", minimumWidth)));
        height  = Math.max(minimumHeight, Number(mainwindowSettings.value("height", minimumHeight)));
        x       = mainwindowSettings.value("x", (Screen.width  - width)  / 2);
        y       = mainwindowSettings.value("y", (Screen.height - height) / 2);

        applicationWindow.onWidthChanged.connect(function() {applicationSettings.setValue("mainwindow/width", width)});
        applicationWindow.onHeightChanged.connect(function() {applicationSettings.setValue("mainwindow/height", height)});
        applicationWindow.onXChanged.connect(function() {applicationSettings.setValue("mainwindow/x", x)});
        applicationWindow.onYChanged.connect(function() {applicationSettings.setValue("mainwindow/y", y)});
    }
    minimumWidth: 1024
    minimumHeight: 540
    visibility: applicationAppearance.visibility
    color: Theme.background
    Material.theme: applicationAppearance.darkMode ? Material.Dark : Material.Light
    Material.accent: Theme.accent
    Material.background: Theme.raised
    Material.foreground: Theme.text

    Rectangle {
        anchors.fill: parent
        color: Theme.background
        z: -1
    }

    Binding {
        target: Theme
        property: "dark"
        value: applicationAppearance.darkMode
    }

    /// view presets shown as tabs in the header and in the command palette
    readonly property var viewPresets: [
        { name: qsTr("Transfer"),    types: ["Magnitude", "Phase", "Impulse"] },
        { name: qsTr("Impulse"),     types: ["Impulse", "Step"] },
        { name: qsTr("RTA"),         types: ["Spectrum"] },
        { name: qsTr("Spectrogram"), types: ["Spectrogram", "Spectrum"] },
        { name: qsTr("SPL"),         types: ["Numeric", "Level"] }
    ]

    /// views saved with "+" in the header ([{name, types}]), kept in the app settings
    property var userViews: loadUserViews()
    function loadUserViews() {
        try {
            var list = JSON.parse(applicationSettings.value("views/user", "[]"));
            return Array.isArray(list) ? list.filter(function (v) {
                return v && typeof v.name === "string" && Array.isArray(v.types) && v.types.length > 0;
            }) : [];
        } catch (e) {
            return [];
        }
    }
    function storeUserViews(list) {
        userViews = list;
        applicationSettings.setValue("views/user", JSON.stringify(list));
    }
    /// adds a view, or replaces the layout of the one with the same name
    function saveUserView(name, types) {
        var list = userViews.slice();
        var view = { name: name, types: types.slice(0, 3) };
        var i = list.findIndex(function (v) { return v.name === name; });
        if (i >= 0) {
            list[i] = view;
        } else {
            list.push(view);
        }
        storeUserViews(list);
    }
    function renameUserView(index, name) {
        var list = userViews.slice();
        if (index < 0 || index >= list.length) {
            return;
        }
        // a rename onto another view's name replaces that view
        list = list.filter(function (v, i) { return i === index || v.name !== name; });
        index = list.indexOf(userViews[index]);
        list[index] = { name: name, types: list[index].types };
        storeUserViews(list);
    }
    function removeUserView(index) {
        storeUserViews(userViews.filter(function (v, i) { return i !== index; }));
    }

    // project title in the header
    property string projectTitle: qsTr("Untitled project")
    /// "opened 10:42" / "saved 10:42" for a project file; empty while the workspace has none
    /// (the title then reads "Untitled project", so the subtitle is just the autosave)
    property string projectStatus: ""
    readonly property string projectSubtitle: (projectStatus ? projectStatus + " · " : "") + autosaveText(autoSaver.lastSaved)
    function shortTime(date) {
        var today = new Date();
        return date.toDateString() === today.toDateString()
                ? Qt.formatTime(date, "hh:mm")
                : Qt.formatDateTime(date, "d MMM hh:mm");
    }
    function autosaveText(date) {
        return date && !isNaN(date.getTime())
                ? qsTr("autosaved %1").arg(shortTime(date))
                : qsTr("autosave on");
    }
    function setProject(url, verb) {
        var path = url ? url.toString() : "";
        if (!path) {
            return;
        }
        var name = decodeURIComponent(path.substring(path.lastIndexOf("/") + 1)).replace(/\.osm$/i, "");
        projectTitle = name;
        projectStatus = verb + " " + shortTime(new Date());
    }
    Connections {
        target: sourceList
        function onLoaded(url) {
            applicationWindow.setProject(url, qsTr("opened"));
        }
    }

    function confirmNewProject() {
        dialog.title = qsTr("Create new workspace?");
        dialog.accepted.connect(newProjectAccepted);
        dialog.rejected.connect(newProjectDone);
        dialog.open();
    }
    /// empty workspace, no project file (menus, header and setup wizard)
    function resetProject() {
        properiesbar.clear();
        sourceList.reset();
        projectTitle = qsTr("Untitled project");
        projectStatus = "";
    }
    function newProjectAccepted() {
        resetProject();
        newProjectDone();
    }
    function newProjectDone() {
        dialog.accepted.disconnect(newProjectAccepted);
        dialog.rejected.disconnect(newProjectDone);
    }

    // live measurement summary for the header and status bar (polled: sources have no aggregate signal)
    property int liveCount: 0
    property int measurementCount: 0
    property var focusedMeasurement: null
    Timer {
        interval: 500
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var live = 0, total = 0, first = null, focused = null;
            for (var i = 0; i < sourceList.count; i++) {
                var source = sourceList.get(i);
                var data = source ? source.data : null;
                if (!data || data.objectName !== "Measurement") {
                    continue;
                }
                total++;
                if (data.active) live++;
                if (!first) first = data;
            }
            var selected = sourceList.selected;
            if (selected && selected.data && selected.data.objectName === "Measurement") {
                focused = selected.data;
            }
            applicationWindow.liveCount = live;
            applicationWindow.measurementCount = total;
            applicationWindow.focusedMeasurement = focused ? focused : first;
        }
    }

    property bool askBeforeClose : true
    onClosing: function (close) {
        if (!askBeforeClose) {
            return;
        }

        dialog.title = qsTr("Close Open Sound Meter?")
        dialog.accepted.connect(closeAccepted);
        dialog.rejected.connect(closeRejected);
        close.accepted = false;
        dialog.open();
    }
    function closeAccepted() {
        askBeforeClose = false;
        autoSaver.stop();
        autoSaver.save();
        close();
    }
    function closeRejected() {
        dialog.accepted.disconnect(closeAccepted);
        dialog.rejected.disconnect(closeRejected);
    }

    Menu.Side {
        id:sideMenu
        interactive: applicationAppearance.showMenuBar ? false : true
    }
    Menu.Top {
        id: topMenu;
    }

    menuBar: (applicationAppearance.showMenuBar ? topMenu : null)

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Workspace.Header {
            id: header
            Layout.fillWidth: true
            projectTitle: applicationWindow.projectTitle
            projectSubtitle: applicationWindow.projectSubtitle
            liveCount: applicationWindow.liveCount
            measurementCount: applicationWindow.measurementCount
            chartsItem: charts
            viewPresets: applicationWindow.viewPresets
            userViews: applicationWindow.userViews
            onSaveViewRequested: applicationWindow.saveUserView(name, types)
            onRenameViewRequested: applicationWindow.renameUserView(index, name)
            onRemoveViewRequested: applicationWindow.removeUserView(index)
            onPaletteRequested: commandPalette.open()
            onAboutRequested: aboutpopup.open()
            onMenuRequested: sideMenu.open()
            onGeneratorPropertiesRequested: panelOpener.open(undefined, "qrc:/workspace/GeneratorInspector.qml")
            onNewSessionRequested: setupWizard.open()
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            SideBar {
                id: righttab
                Layout.fillHeight: true
                Layout.preferredWidth: applicationWindow.narrowWindow ? 230 : 270
            }

            Charts {
                id: charts
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: 12
            }

            Workspace.Inspector {
                id: workspaceInspector
                Layout.fillHeight: true
                Layout.preferredWidth: 320
                visible: hasContent || applicationWindow.width >= 1280
                onCloseRequested: panelOpener.reset()
            }
        }

        Workspace.StatusBar {
            Layout.fillWidth: true
            measurement: applicationWindow.focusedMeasurement
            sourceCount: sourceList.count
            onRemoteRequested: panelOpener.open(undefined, "qrc:/workspace/RemoteInspector.qml")
        }
    }

    PanelOpener {
        id: panelOpener
        inspector: workspaceInspector
    }

    Workspace.CommandPalette {
        id: commandPalette
        chartsItem: charts
        viewPresets: applicationWindow.viewPresets
        userViews: applicationWindow.userViews
        onSaveViewRequested: header.openSaveView(null)
        onRemoveViewRequested: applicationWindow.removeUserView(index)
        propertiesBar: panelOpener
    }

    Workspace.SetupWizard {
        id: setupWizard
        chartsItem: charts
    }
    Shortcut {
        sequence: "Ctrl+Shift+N"
        context: Qt.ApplicationShortcut
        onActivated: setupWizard.visible ? setupWizard.close() : setupWizard.open()
    }

    Shortcut {
        sequence: "Ctrl+K"
        context: Qt.ApplicationShortcut
        onActivated: commandPalette.visible ? commandPalette.close() : commandPalette.open()
    }

    // moved here from SideBar / Generator, which no longer host these controls
    Shortcut {
        sequence: "Ctrl+1"
        onActivated: charts.count = 1
    }
    Shortcut {
        sequence: "Ctrl+2"
        onActivated: charts.count = 2
    }
    Shortcut {
        sequence: "Ctrl+3"
        onActivated: charts.count = 3
    }
    Shortcut {
        sequence: "Ctrl+4"
        onActivated: charts.autoHeight()
    }
    Shortcut {
        sequence: "Ctrl+G"
        onActivated: header.generator.enabled = !header.generator.enabled
    }

    About {
        id: aboutpopup
        x: 100
        y: 100
        width: applicationWindow.width - 200
        height: applicationWindow.height - 200
        // open once; the dialog's own "Show on startup" box only affects the next start
        Component.onCompleted: if (applicationAppearance.showAboutOnStartup) open()
    }

    Updater {
        id: update
    }

    Message {
        id: message

        Connections {
            target: notifier
            function onNewMessage(title, text) {
                message.showError(title + "<br/>" + text);
            }
        }
    }

    ModalDialog {
        id: dialog
    }

    Shortcuts {
        id:shortcutsPopup
        anchors.centerIn: parent
    }

    FileDialog {
        id: saveDialog
        selectExisting: false
        title: qsTr("Please choose a file's name")
        folder: (typeof shortcuts !== 'undefined' ? shortcuts.home : Filesystem.StandardFolder.Home)
        defaultSuffix: "osm"
        nameFilters: ["Open Sound Meter (*.osm)"]
        onAccepted: {
            if (sourceList.save(saveDialog.fileUrl)) {
                applicationWindow.setProject(saveDialog.fileUrl, qsTr("saved"));
            }
        }
    }

    FileDialog {
        id: openDialog
        selectExisting: true
        title: qsTr("Please choose a file's name")
        folder: (typeof shortcuts !== 'undefined' ? shortcuts.home : Filesystem.StandardFolder.Home)
        defaultSuffix: "osm"
        nameFilters: ["Open Sound Meter (*.osm)"]
        onAccepted: function() {
            applicationWindow.properiesbar.clear();
            if (!sourceList.load(openDialog.fileUrl)) {
                message.showError(qsTr("could not open the file"));
            }
        }
    }

    FileDialog {
        id: importDialog
        selectExisting: true
        title: qsTr("Please choose a file's name")
        folder: (typeof shortcuts !== 'undefined' ? shortcuts.home : Filesystem.StandardFolder.Home)
        defaultSuffix: "txt"
        nameFilters: [
            "txt transfer data file (*.txt *.cal)",
            "csv transfer data file (*.csv)",
            "txt impulse data file (*.txt)",
            "csv impulse data file (*.csv)",
            "wav impulse data file (*.wav)"
        ]
        onAccepted: function() {
            applicationWindow.properiesbar.clear();
            if (!sourceList.import(importDialog.fileUrl, nameFilters.indexOf(selectedNameFilter))) {
                message.showError(qsTr("could not open the file"));
            }
        }
    }
}
