/**
 *  OSM
 *  Copyright (C) 2026  Open Sound Meter contributors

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
import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts 1.15
import Theme 1.0

/**
 * Command palette (Ctrl/⌘+K): search and run actions, jump to source settings, switch views.
 * Commands are rebuilt every time the palette opens, so they reflect the current sources.
 */
Popup {
    id: root

    property var chartsItem: null           // Charts.qml instance
    property var viewPresets: []            // [{name, types}]
    property var userViews: []              // views saved with "+" in the header, same shape
    signal saveViewRequested()
    signal removeViewRequested(int index)
    property var propertiesBar: null        // PanelOpener.qml instance
    property var commands: []               // [{section, title, subject, subjectColor, detail, shortcut, swatch, keywords, run}]

    parent: Overlay.overlay
    modal: true
    focus: true
    padding: 0
    x: Math.round((parent.width - width) / 2)
    y: Math.min(110, Math.round(parent.height * 0.12))
    width: Math.min(680, parent.width - 32)
    height: Math.min(contentColumn.implicitHeight, parent.height - y - 24)
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    Overlay.modal: Rectangle {
        color: Theme.dark ? "#99000000" : "#55000000"
    }

    background: Rectangle {
        radius: 14
        color: Theme.raised
        border.color: Theme.borderStrong
    }

    onOpened: {
        commands = buildCommands();
        search.text = "";
        filter();
        search.forceActiveFocus();
    }

    ListModel { id: results }

    contentItem: ColumnLayout {
        id: contentColumn
        spacing: 0

        // search field
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 16
            Layout.leftMargin: 18
            Layout.rightMargin: 18
            spacing: 12

            Canvas {
                implicitWidth: 18; implicitHeight: 18
                property color stroke: Theme.textMuted
                onStrokeChanged: requestPaint()
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.reset();
                    ctx.strokeStyle = stroke;
                    ctx.lineWidth = 1.8;
                    ctx.lineCap = "round";
                    ctx.beginPath();
                    ctx.arc(7.8, 7.8, 5.6, 0, 2 * Math.PI);
                    ctx.moveTo(12.2, 12.2);
                    ctx.lineTo(16.5, 16.5);
                    ctx.stroke();
                }
            }

            // Basic, not Material: Qt 6 Material floats the placeholder above the field once there is text
            Basic.TextField {
                id: search
                Layout.fillWidth: true
                placeholderText: qsTr("Search commands, sources and views")
                placeholderTextColor: Theme.textFaint
                color: Theme.text
                font.pixelSize: 17
                selectionColor: Theme.accent
                selectedTextColor: Theme.primaryText
                background: null
                leftPadding: 0
                selectByMouse: true
                onTextChanged: root.filter()

                Keys.onUpPressed: list.decrementCurrentIndex()
                Keys.onDownPressed: list.incrementCurrentIndex()
                Keys.onPressed: function (event) {
                    if (event.key === Qt.Key_PageDown) {
                        list.currentIndex = Math.min(results.count - 1, list.currentIndex + 8);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageUp) {
                        list.currentIndex = Math.max(0, list.currentIndex - 8);
                        event.accepted = true;
                    }
                }
                Keys.onReturnPressed: root.runCurrent()
                Keys.onEnterPressed: root.runCurrent()
                Keys.onEscapePressed: root.close()
            }

            Kbd { text: "esc" }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.border
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(64, Math.min(contentHeight, 520))
            Layout.margins: 8
            clip: true
            model: results
            currentIndex: 0
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            ScrollIndicator.vertical: ScrollIndicator {}

            section.property: "section"
            section.delegate: SectionLabel {
                text: section
                leftPadding: 10
                topPadding: 10
                bottomPadding: 4
            }

            delegate: AbstractButton {
                id: row
                width: ListView.view.width
                implicitHeight: 40
                hoverEnabled: true
                readonly property bool current: ListView.isCurrentItem
                onHoveredChanged: if (hovered) list.currentIndex = index
                onClicked: root.run(model.commandIndex)

                background: Rectangle {
                    radius: 8
                    color: row.current ? Theme.selected : "transparent"
                }

                contentItem: RowLayout {
                    spacing: 12

                    Item {
                        Layout.leftMargin: 4
                        implicitWidth: 18; implicitHeight: 18
                        Rectangle {
                            anchors.fill: parent
                            radius: 4
                            visible: model.swatch.length > 0
                            color: model.swatch.length > 0 ? model.swatch : "transparent"
                        }
                        Label {
                            anchors.centerIn: parent
                            visible: model.swatch.length === 0
                            text: model.glyph
                            color: row.current ? Theme.text : Theme.textMuted
                            font.pixelSize: 14
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        textFormat: Text.StyledText
                        text: root.escapeHtml(model.title) + (model.subject.length > 0 ?
                                  " · <font color='" + model.subjectColor + "'>" + root.escapeHtml(model.subject) + "</font>" : "")
                        elide: Text.ElideRight
                        color: Theme.text
                        font.pixelSize: 14
                    }

                    Label {
                        visible: model.detail.length > 0
                        text: model.detail
                        color: Theme.textMuted
                        font.family: Theme.monoFamily
                        font.pixelSize: 12
                    }

                    Kbd {
                        Layout.rightMargin: 4
                        text: Theme.shortcutText(model.shortcut)
                        framed: false
                    }
                }
            }

            Label {
                anchors.centerIn: parent
                visible: results.count === 0
                text: qsTr("No matching commands")
                color: Theme.textFaint
                topPadding: 24
                bottomPadding: 24
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.border
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 10
            Layout.leftMargin: 18
            Layout.rightMargin: 18
            spacing: 18

            component FooterHint: Label {
                property string keys
                property string action
                textFormat: Text.StyledText
                text: "<font face='" + Theme.monoFamily + "'>" + keys + "</font> " + action
                color: Theme.textFaint
                font.pixelSize: 12
            }

            FooterHint { keys: "↑↓"; action: qsTr("move") }
            FooterHint { keys: "↵"; action: qsTr("run") }
            FooterHint { keys: "esc"; action: qsTr("close") }
            Item { Layout.fillWidth: true }
            Label {
                text: qsTr("%n result(s)", "", results.count)
                color: Theme.textFaint
                font.pixelSize: 12
            }
        }
    }

    // ---------------------------------------------------------------------
    function escapeHtml(text) {
        return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }

    function filter() {
        var query = search.text.trim().toLowerCase();
        var tokens = query.length ? query.split(/\s+/) : [];
        var matches = [];

        for (var i = 0; i < commands.length; i++) {
            var c = commands[i];
            var title = (c.title + " " + (c.subject || "")).toLowerCase();
            var haystack = (title + " " + c.section + " " + (c.keywords || "")).toLowerCase();
            var ok = true;
            for (var t = 0; t < tokens.length && ok; t++) {
                ok = haystack.indexOf(tokens[t]) >= 0;
            }
            if (!ok) {
                continue;
            }
            // rank: title starts with the query, a title word starts with it, anything else
            var rank = 2;
            if (query.length) {
                if (title.indexOf(query) === 0) {
                    rank = 0;
                } else if ((" " + title).indexOf(" " + tokens[0]) >= 0) {
                    rank = 1;
                }
            }
            matches.push({ index: i, rank: rank });
        }

        // with a query, keep sections in order of their best match
        if (query.length) {
            var sectionRank = {};
            matches.forEach(function (m) {
                var s = commands[m.index].section;
                sectionRank[s] = Math.min(sectionRank[s] === undefined ? 9 : sectionRank[s], m.rank);
            });
            matches.sort(function (a, b) {
                var sa = commands[a.index].section, sb = commands[b.index].section;
                if (sa !== sb) {
                    return (sectionRank[sa] - sectionRank[sb]) || (a.index - b.index);
                }
                return (a.rank - b.rank) || (a.index - b.index);
            });
        }

        results.clear();
        matches.forEach(function (m) {
            var c = commands[m.index];
            results.append({
                commandIndex: m.index,
                section: c.section,
                title: c.title,
                subject: c.subject || "",
                subjectColor: c.subjectColor ? String(c.subjectColor) : String(Theme.accent),
                detail: c.detail || "",
                shortcut: c.shortcut || "",
                swatch: c.swatch ? String(c.swatch) : "",
                glyph: c.glyph || "›"
            });
        });
        list.currentIndex = results.count ? 0 : -1;
        list.positionViewAtBeginning();
    }

    function runCurrent() {
        if (list.currentIndex >= 0 && list.currentIndex < results.count) {
            run(results.get(list.currentIndex).commandIndex);
        }
    }

    function run(commandIndex) {
        var command = commands[commandIndex];
        close();
        if (command && command.run) {
            // run after the popup has closed, so dialogs opened by the command get focus
            Qt.callLater(command.run);
        }
    }

    // --- commands --------------------------------------------------------
    readonly property var propertiesByType: ({
        "Measurement":  "qrc:/workspace/MeasurementInspector.qml",
        "Stored":       "qrc:/workspace/StoredInspector.qml",
        "Union":        "qrc:/workspace/UnionInspector.qml",
        "StandardLine": "qrc:/workspace/StandardLineInspector.qml",
        "Filter":       "qrc:/workspace/FilterInspector.qml",
        "Equalizer":    "qrc:/workspace/EqualizerInspector.qml",
        "Windowing":    "qrc:/workspace/WindowingInspector.qml",
        "Group":        "qrc:/workspace/GroupInspector.qml"
    })

    function msText(samples, sampleRate) {
        return Number(1000 * samples / Math.max(1, sampleRate)).toLocaleString(Qt.locale(), 'f', 2) + " ms";
    }

    function openSource(index) {
        var source = sourceList.get(index);
        if (!source || !source.data) {
            return;
        }
        sourceList.selectedIndex = index;
        var qml = propertiesByType[source.data.objectName];
        if (qml && propertiesBar) {
            propertiesBar.open(source, qml);
        }
    }

    function storeSource(data) {
        var stored = data.store();
        if (stored && stored.data) {
            stored.data.autoName(data.name);
            stored.data.active = true;
            sourceList.appendItem(stored, true);
        }
    }

    function forEachMeasurement(callback) {
        for (var i = 0; i < sourceList.count; i++) {
            var source = sourceList.get(i);
            if (source && source.data && source.data.objectName === "Measurement") {
                callback(source.data, i);
            }
        }
    }

    function buildCommands() {
        var list = [];
        var add = function (c) { list.push(c); };
        var selected = sourceList.selected;
        var selectedData = selected && selected.data ? selected.data : null;
        var gen = remoteClient.controlledGenerator && remoteClient.controlledGenerator.data ?
                    remoteClient.controlledGenerator.data : generatorModel;

        // Actions
        var A = qsTr("Actions");
        if (selectedData && selectedData.objectName === "Measurement") {
            add({ section: A, glyph: "◎", title: qsTr("Apply estimated delay"), subject: selectedData.name,
                  subjectColor: selectedData.color, shortcut: "Ctrl+9", keywords: "find delay estimate",
                  detail: msText(selectedData.estimated, selectedData.sampleRate),
                  run: function () { selectedData.delay = selectedData.estimated; } });
            add({ section: A, glyph: "⤓", title: qsTr("Store snapshot"), subject: selectedData.name,
                  subjectColor: selectedData.color, shortcut: "Ctrl+C", keywords: "store save capture",
                  run: function () { storeSource(selectedData); } });
            add({ section: A, glyph: "±", title: qsTr("Invert polarity"), subject: selectedData.name,
                  subjectColor: selectedData.color, detail: selectedData.polarity ? qsTr("inverted") : qsTr("normal"),
                  run: function () { selectedData.polarity = !selectedData.polarity; } });
        }
        add({ section: A, glyph: "◎", title: qsTr("Apply estimated delay to all measurements"), keywords: "find delay estimate",
              run: function () { forEachMeasurement(function (m) { m.delay = m.estimated; }); } });
        add({ section: A, glyph: "⤓", title: qsTr("Store all active measurements"), shortcut: "Ctrl+X",
              keywords: "store snapshot save capture",
              run: function () {
                  for (var i = 0; i < sourceList.count; i++) {
                      var s = sourceList.get(i).data;
                      if (s && s.active) storeSource(s);
                  }
              } });
        add({ section: A, glyph: "⟲", title: qsTr("Reset averages"), shortcut: "Ctrl+R", keywords: "clear buffers",
              run: function () { forEachMeasurement(function (m) { m.resetAverage(); }); } });
        add({ section: A, glyph: "∿", title: gen.enabled ? qsTr("Stop generator") : qsTr("Start generator"),
              shortcut: "Ctrl+G", keywords: "generator noise signal on off",
              run: function () { gen.enabled = !gen.enabled; } });
        add({ section: A, glyph: "∿", title: qsTr("Generator settings"), keywords: "generator noise signal type level",
              run: function () { propertiesBar.open(undefined, "qrc:/workspace/GeneratorInspector.qml"); } });
        add({ section: A, glyph: "◠", title: targetTraceModel.show ? qsTr("Hide target curve") : qsTr("Show target curve"),
              shortcut: "Ctrl+T", keywords: "target trace house curve",
              run: function () { targetTraceModel.show = !targetTraceModel.show; } });
        add({ section: A, glyph: "+", title: qsTr("Add measurement"), shortcut: "Ctrl+A", keywords: "new source",
              run: function () { sourceList.addMeasurement(); } });
        add({ section: A, glyph: "+", title: qsTr("Add math source"), shortcut: "Ctrl+M", keywords: "union sum average new source",
              run: function () { sourceList.addUnion(); } });
        add({ section: A, glyph: "+", title: qsTr("Add group"), shortcut: "Ctrl+0", keywords: "new source folder",
              run: function () { sourceList.addGroup(); } });
        add({ section: A, glyph: "+", title: qsTr("Add equalizer"), shortcut: "Ctrl+E", keywords: "eq new source",
              run: function () { sourceList.addEqualizer(); } });
        add({ section: A, glyph: "+", title: qsTr("Add filter"), shortcut: "Ctrl+F", keywords: "new source",
              run: function () { sourceList.addFilter(); } });
        add({ section: A, glyph: "+", title: qsTr("Add windowing"), shortcut: "Ctrl+W", keywords: "new source",
              run: function () { sourceList.addWindowing(); } });
        add({ section: A, glyph: "+", title: qsTr("Add standard line"), shortcut: "Ctrl+L", keywords: "new source",
              run: function () { sourceList.addStandardLine(); } });

        // Sources
        var S = qsTr("Sources");
        for (var i = 0; i < sourceList.count; i++) {
            var source = sourceList.get(i);
            if (!source || !source.data) {
                continue;
            }
            (function (data, index) {
                add({ section: S, swatch: data.color, title: data.name + " › " + qsTr("Settings"),
                      keywords: data.objectName + " properties open select",
                      run: function () { openSource(index); } });
                if (data.objectName === "Measurement") {
                    add({ section: S, swatch: data.color, title: data.name + " › " + qsTr("Delay"),
                          detail: msText(data.delay, data.sampleRate), keywords: "delay estimate",
                          run: function () { openSource(index); } });
                    add({ section: S, swatch: data.color,
                          title: data.name + " › " + (data.active ? qsTr("Hide") : qsTr("Show")),
                          keywords: "visible active toggle",
                          run: function () { data.active = !data.active; } });
                }
            })(source.data, i);
        }

        // Views
        var V = qsTr("Views");
        viewPresets.forEach(function (preset) {
            add({ section: V, glyph: "▦", title: qsTr("%1 view").arg(preset.name), detail: preset.types.join(" · "),
                  keywords: "layout preset",
                  run: function () { chartsItem.applyLayout(preset.types); } });
        });
        userViews.forEach(function (view, index) {
            add({ section: V, glyph: "▦", title: qsTr("%1 view").arg(view.name), detail: view.types.join(" · "),
                  keywords: "layout user saved",
                  run: function () { chartsItem.applyLayout(view.types); } });
            add({ section: V, glyph: "▦", title: qsTr("Delete %1 view").arg(view.name), detail: view.types.join(" · "),
                  keywords: "layout user saved remove",
                  run: function () { root.removeViewRequested(index); } });
        });
        add({ section: V, glyph: "+", title: qsTr("Save layout as view…"), detail: chartsItem.layoutTypes.join(" · "),
              keywords: "layout user add new tab",
              run: function () { root.saveViewRequested(); } });
        [1, 2, 3].forEach(function (n) {
            add({ section: V, glyph: "▤", title: qsTr("%n plot(s)", "", n), shortcut: "Ctrl+" + n, keywords: "layout panes count",
                  run: function () { chartsItem.count = n; } });
        });
        add({ section: V, glyph: "▤", title: qsTr("Equalize plot heights"), shortcut: "Ctrl+4", keywords: "layout panes",
              run: function () { chartsItem.autoHeight(); } });
        var types = applicationAppearance.experimentFunctions ?
                    ["Spectrum", "Magnitude", "Phase", "Impulse", "Step", "Coherence", "Group Delay", "Phase Delay",
                     "Spectrogram", "Level", "Numeric", "Crest Factor", "Nyquist"] :
                    ["Spectrum", "Magnitude", "Phase", "Impulse", "Step", "Coherence", "Group Delay",
                     "Spectrogram", "Level", "Numeric"];
        types.forEach(function (type) {
            add({ section: V, glyph: "▦", title: qsTr("Show %1 plot").arg(type), keywords: "chart graph",
                  run: function () { chartsItem.showType(type); } });
        });
        add({ section: V, glyph: "◐", title: applicationAppearance.darkMode ? qsTr("Light mode") : qsTr("Dark mode"),
              shortcut: "Ctrl+D", keywords: "theme appearance colors",
              run: function () { applicationAppearance.darkMode = !applicationAppearance.darkMode; } });
        add({ section: V, glyph: "⌗", title: qsTr("Calculator"), shortcut: "Ctrl+Shift+K", keywords: "wavelength frequency distance",
              run: function () { propertiesBar.open(null, "qrc:/workspace/CalculatorInspector.qml"); } });

        // File
        var F = qsTr("File");
        add({ section: F, glyph: "▢", title: qsTr("New session…"), shortcut: "Ctrl+Shift+N",
              keywords: "setup wizard rig interface inputs loopback template",
              run: function () { setupWizard.open(); } });
        add({ section: F, glyph: "▢", title: qsTr("New project"), shortcut: "Ctrl+N", keywords: "workspace reset clear",
              run: function () { applicationWindow.confirmNewProject(); } });
        add({ section: F, glyph: "▢", title: qsTr("Open project…"), shortcut: "Ctrl+O", keywords: "load file",
              run: function () { openDialog.open(); } });
        add({ section: F, glyph: "▢", title: qsTr("Save project…"), shortcut: "Ctrl+S", keywords: "file",
              run: function () { saveDialog.open(); } });
        add({ section: F, glyph: "▢", title: qsTr("Import transfer or impulse…"), shortcut: "Ctrl+I", keywords: "txt csv wav file",
              run: function () { importDialog.open(); } });
        add({ section: F, glyph: "⇄", title: qsTr("Remote settings"), keywords: "network server client",
              run: function () { propertiesBar.open(undefined, "qrc:/workspace/RemoteInspector.qml"); } });

        // Help
        var H = qsTr("Help");
        add({ section: H, glyph: "?", title: qsTr("Keyboard shortcuts"), shortcut: "F1",
              run: function () { shortcutsPopup.open(); } });
        add({ section: H, glyph: "?", title: qsTr("About Open Sound Meter"), shortcut: "F2",
              run: function () { aboutpopup.open(); } });
        add({ section: H, glyph: "?", title: qsTr("Check for updates"), shortcut: "F3",
              run: function () { update.show(); } });

        return list;
    }
}
