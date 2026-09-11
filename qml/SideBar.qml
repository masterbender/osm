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
import QtQuick.Controls 1.4
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.3
import QtQml 2.2
import QtQml.Models 2.3
import QtQuick.Controls.Material 2.12

import SourceModel 1.0
import OpenSoundMeter 1.0
import "elements"
import "source"

/**
 * SideBar
 *
 * There are all current active measurements, stores and sound sources
 * at the sidebar item.
 *
 * For detail settings the bottom bar is used.
 */
Item {
    id: root
    property Item list : sideList
    property int colorIndex: 6;

    readonly property int minimumSidebarWidth: 160
    readonly property int maximumSidebarWidth: 500
    property real sidebarWidth: applicationSettings.value("layout/sidebar/width", 200)
    onSidebarWidthChanged: applicationSettings.setValue("layout/sidebar/width", sidebarWidth)

    Layout.preferredWidth: sidebarWidth
    Layout.minimumWidth: minimumSidebarWidth
    Layout.maximumWidth: maximumSidebarWidth

    MouseArea {
        id: dragHandle
        width: 6
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        hoverEnabled: true
        cursorShape: Qt.SizeHorCursor
        z: 1

        property real pressX: 0
        property real pressWidth: 0

        onPressed: {
            pressX = mapToItem(applicationWindow.contentItem, mouse.x, mouse.y).x;
            pressWidth = root.sidebarWidth;
        }
        onPositionChanged: {
            if (!pressed) {
                return;
            }
            var globalX = mapToItem(applicationWindow.contentItem, mouse.x, mouse.y).x;
            var delta = pressX - globalX;
            root.sidebarWidth = Math.max(root.minimumSidebarWidth,
                                          Math.min(root.maximumSidebarWidth, pressWidth + delta));
        }

        Rectangle {
            anchors.fill: parent
            color: dragHandle.pressed ? Material.accent : (dragHandle.containsMouse ? Colors.dragHandleHover : "transparent")
        }
    }

    ColumnLayout {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: dragHandle.right
        anchors.right: parent.right
        spacing: 5

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            DropDown {
                id: chartsCount
                Layout.alignment: Qt.AlignHCenter
                model: ["Single", "Double", "Three"]
                currentIndex: charts.count - 1
                onCurrentIndexChanged: {
                    applicationWindow.charts.count = currentIndex + 1
                }

                Shortcut {
                    sequence: applicationShortcuts.sequences["showChart1"]
                    onActivated: chartsCount.currentIndex = 0;
                }
                Shortcut {
                    sequence: applicationShortcuts.sequences["showChart2"]
                    onActivated: chartsCount.currentIndex = 1;
                }
                Shortcut {
                    sequence: applicationShortcuts.sequences["showChart3"]
                    onActivated: chartsCount.currentIndex = 2;
                }
                Shortcut {
                    sequence: applicationShortcuts.sequences["chartsEqualHeights"]
                    onActivated: {
                        applicationWindow.charts.autoHeight();
                    }
                }
            }
            Button {
                font.family: "Lucide"
                font.pixelSize: 30
                text: "\ue115"
                flat: true
                onClicked: applicationWindow.sideMenu.open();
                visible: applicationAppearance.showMenuBar ? false : true
            }
        }

        Generator {}

        TargetTrace {
            visible: targetTraceModel.show
        }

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

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 50
                    visible: sideList.depth > 1
                    color: "transparent"
                    border.color: group && group.data ? group.data.color : "transparent"

                    RowLayout {
                        height: 50
                        width: parent.width

                        Label {
                            Layout.preferredWidth: 28+16
                            font.family: "Lucide"
                            text: "\ue06e"
                            horizontalAlignment: Qt.AlignHCenter
                        }

                        Label {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            text: group && group.data ? group.data.name : ""
                            font.bold: true
                        }

                    }
                    TapHandler {
                        onDoubleTapped: sideList.pop();
                        onTapped: {
                            if (group && group.data) {
                                switch (group.data.objectName) {
                                    case "Group":
                                        applicationWindow.properiesbar.open(group, "qrc:/source/GroupProperties.qml");
                                        break;
                                    case "Equalizer":
                                        applicationWindow.properiesbar.open(group, "qrc:/source/EqualizerProperties.qml");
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
                }
            }
        }

        Shortcut {
            sequence: applicationShortcuts.sequences["storeAll"]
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
            sequence: applicationShortcuts.sequences["resetAverages"]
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

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 8

            MouseArea {
                Layout.alignment: Qt.AlignCenter
                Layout.preferredHeight: aboutButton.height + aboutButton.topPadding + aboutButton.bottomPadding
                Layout.fillWidth: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    aboutpopup.open();
                }

                RowLayout {
                    spacing: 0
                    anchors.fill: parent
                    Layout.alignment: Qt.AlignCenter
                    Item {
                        Layout.fillWidth: true
                    }

                    Image {
                        id: logoImage
                        source: "qrc:/images/icons/white80.png"
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: 30
                        Layout.alignment: Qt.AlignCenter

                        RotationAnimation on rotation {
                            id: rotateImage
                            from: 0
                            to: 360
                            duration: 1200
                        }

                        Timer {
                            interval: 614657
                            running: true
                            repeat: true
                            onTriggered: rotateImage.start()
                        }
                    }

                    Label {
                        id:aboutButton
                        text: "ABOUT"
                        verticalAlignment: Text.AlignVCenter
                        rightPadding: 8
                        leftPadding: 8
                        bottomPadding: 8
                        topPadding: 8
                        font.pointSize: 11
                        Material.foreground: Material.Indigo
                        height: 48
                    }

                    Item {
                        Layout.fillWidth: true
                    }
                }
            }

            Button {
                font.family: "Lucide"
                text: "\ue25f"
                flat: true

                PropertiesOpener {
                   propertiesQml: "qrc:/RemoteProperties.qml"
                   onClicked: {
                       open();
                   }
                }
            }

            Item {
                Layout.preferredWidth: 0.1
            }
        }
    }
}
