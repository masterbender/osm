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
import QtQuick 2.15
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.3
import QtQml 2.2
import QtQml.Models 2.3
import QtQuick.Controls.Material 2.12

import SourceModel 1.0
import OpenSoundMeter 1.0
import "elements"
import "source"
import "workspace"
import Theme 1.0

/**
 * SideBar
 *
 * There are all current active measurements, stores and sound sources
 * at the sidebar item.
 *
 * For detail settings the bottom bar is used.
 */
Item {
    property Item list : sideList
    property int colorIndex: 6;

    Rectangle {
        anchors.fill: parent
        color: Theme.surface
    }
    Rectangle {
        anchors.right: parent.right
        width: 1
        height: parent.height
        color: Theme.border
    }

    Menu {
        id: addMenu
        MenuItem { text: qsTr("Measurement");   onTriggered: sourceList.addMeasurement() }
        MenuItem { text: qsTr("Math source");   onTriggered: sourceList.addUnion() }
        MenuItem { text: qsTr("Group");         onTriggered: sourceList.addGroup() }
        MenuSeparator {}
        MenuItem { text: qsTr("Equalizer");     onTriggered: sourceList.addEqualizer() }
        MenuItem { text: qsTr("Filter");        onTriggered: sourceList.addFilter() }
        MenuItem { text: qsTr("Windowing");     onTriggered: sourceList.addWindowing() }
        MenuItem { text: qsTr("Standard line"); onTriggered: sourceList.addStandardLine() }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        anchors.rightMargin: 13
        spacing: 10

        StackView {
            id: sideList
            Layout.fillHeight: true
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            Layout.margins: 0

            initialItem: sourceLayoutComponent

            function openGroup(group) {
                sideList.push(sourceLayoutComponent, { group: group });
            }
        }
        Component {
            id: sourceLayoutComponent

            ColumnLayout {
                property var group : null
                property alias sources : sourcesLayout.sources
                spacing: 0

                // header of an opened group or equalizer: back, name, source count.
                // Click opens its settings; dropping a source here moves it out of the group.
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    Layout.bottomMargin: 8
                    visible: sideList.depth > 1
                    radius: Theme.radius
                    color: Theme.raised
                    border.width: 1
                    border.color: group && group.data ? group.data.color : Theme.border

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 10
                        spacing: 8

                        PanelButton {
                            implicitWidth: 28
                            implicitHeight: 28
                            text: "‹"
                            font.pixelSize: 16
                            onClicked: sideList.pop()
                            ToolTip.visible: hovered
                            ToolTip.delay: 600
                            ToolTip.text: qsTr("Back to all sources")
                        }

                        Rectangle {
                            width: 10; height: 10; radius: 3
                            color: group && group.data ? group.data.color : "transparent"
                        }

                        Label {
                            Layout.fillWidth: true
                            text: group && group.data ? group.data.name : ""
                            elide: Text.ElideRight
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            color: Theme.text
                        }

                        Label {
                            text: group && group.data && group.data.sourceList ? group.data.sourceList.count : ""
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.textFaint
                        }
                    }

                    TapHandler {
                        onDoubleTapped: sideList.pop();
                        onTapped: {
                            if (group && group.data) {
                                switch (group.data.objectName) {
                                    case "Group":
                                        applicationWindow.properiesbar.open(group, "qrc:/workspace/GroupInspector.qml");
                                        break;
                                    case "Equalizer":
                                        applicationWindow.properiesbar.open(group, "qrc:/workspace/EqualizerInspector.qml");
                                    break;
                                }
                            }
                        }
                    }

                    DropArea {
                        anchors { fill: parent; margins: 0 }
                        onDropped: {
                            var parentItemInStack = sideList.get(sideList.index - 1, StackView.DontLoad);
                            var parentSources = parentItemInStack.sources;
                            var target = drag.source.source;

                            if (!sources || !group || !target) {
                                return;
                            }
                            var source = group.data.pop(target.uuid, false);
                            if (source) {
                                parentSources.takeItem(source);
                            }
                        }
                    }
                }

                SourceLayout {
                    id: sourcesLayout
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    sources: group ? group.data.sourceList : sourceList
                    showAdd: !group
                    // an equalizer's bands stay in it
                    allowGrouping: !group || (group.data && group.data.objectName === "Group")
                    emptyText: !group || !group.data ? "" :
                               group.data.objectName === "Equalizer" ? qsTr("No bands yet. Set the number of bands in the equalizer's settings.") :
                               qsTr("No sources here yet. To add one, right-click it in the full list and choose Move to group.")
                }
            }
        }

        Shortcut {
            sequence: "Ctrl+X"
            context: Qt.ApplicationShortcut
            onActivated: {
                for (var i = 0; i < sourceList.count; i++) {
                    let source = sourceList.get(i).data;
                    if ( source && source.active ) {
                        var stored = source.store();
                        if (stored && stored.data) {
                            stored.data.autoName(source.name);
                            stored.data.active = true;
                            sourceList.appendItem(stored, true);
                        }
                    }
                }
            }
        }

        Shortcut {
            sequence: "Ctrl+R"
            context: Qt.ApplicationShortcut
            onActivated: {
                for (var i = 0; i < sourceList.count; i++) {
                    let source = sourceList.get(i).data;
                    if (source && source.objectName === "Measurement"){
                        source.resetAverage();
                    }
                }
            }
        }

        TargetTrace {
            Layout.fillWidth: true
            visible: targetTraceModel.show
        }

        PanelButton {
            Layout.fillWidth: true
            implicitHeight: 40
            variant: "dashed"
            text: qsTr("+ Add source · group · math")
            onClicked: addMenu.popup()
        }
    }
}
