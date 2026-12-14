/**
 *  OSM
 *  Copyright (C) 2024  Pavel Smokotnin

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
import Theme 1.0
import "elements"
import "source"
import "workspace"

/**
 * Source list, grouped into sections (live measurements, math & filters, groups, stored).
 * The sections are a view of the list: its own order (used for plotting and saving) is kept.
 * Row numbers here are not list indexes; sourceModel.listIndex()/rowOf() convert them.
 */
ListView {
    id: sideList
    property var sources : null;
    /// show the "+" for new measurements (the top-level list only)
    property bool showAdd: true
    /// shown when the list is empty (an opened group or equalizer)
    property string emptyText: ""
    /// the sources of an expanded group, inside its row: no sections, no scrolling of its own
    property bool nested: false
    /// height a nested list needs for all its rows (or for emptyText)
    readonly property real nestedHeight: count === 0 && emptyText.length > 0 ? emptyLabel.implicitHeight : contentHeight
    /// rows can be moved between groups (the top list and groups; not an equalizer's bands)
    property bool allowGrouping: true

    readonly property var sectionTitles: ({
        "live":   qsTr("Live measurements"),
        "math":   qsTr("Math & filters"),
        "groups": qsTr("Groups"),
        "stored": qsTr("Stored")
    })

    Component {
        id: measurementDelegate
        Measurement {
            width: sideList.width
            dataModel: modelData
            highlight: modelHighlight
            hovered: modelHovered
        }
    }
    Component {
        id: storedDelegate
        Stored {
            width: sideList.width
            dataModel: modelData
            highlight: modelHighlight
            hovered: modelHovered
        }
    }
    Component {
        id: unionDelegate
        Union {
            width: sideList.width
            dataModel: modelData
            highlight: modelHighlight
            hovered: modelHovered
        }
    }
    Component {
        id: standardLineDelegate
        StandardLine {
            width: sideList.width
            dataModel: modelData
            highlight: modelHighlight
            hovered: modelHovered
        }
    }
    Component {
        id: filterDelegate
        Filter {
            width: sideList.width
            dataModel: modelData
            highlight: modelHighlight
            hovered: modelHovered
        }
    }
    Component {
        id: equalizerDelegate
        Equalizer {
            width: sideList.width
            dataModel: modelData
            highlight: modelHighlight
            hovered: modelHovered
        }
    }
    Component {
        id: windowingDelegate
        Windowing {
            width: sideList.width
            dataModel: modelData
            highlight: modelHighlight
            hovered: modelHovered
        }
    }
    Component {
        id: groupDelegate
        Group {
            width: sideList.width
            dataModel: modelData
            highlight: modelHighlight
            hovered: modelHovered
        }
    }

    Component {
        id: remoteItemDelegate
        RemoteItem {
            width: sideList.width
            dataModel: modelData
            highlight: modelHighlight
            hovered: modelHovered
        }
    }

    spacing: 0
    reuseItems: false
    interactive: !nested
    // a nested list is as high as its rows, so build them all
    cacheBuffer: nested ? 100000 : 320
    model: SourceModel {
        id: sourceModel
        unrollGroups: false
        sectioned: !sideList.nested
        list: sources
    }

    /// right-click menu of a row: move it between groups
    Menu {
        id: rowMenu
        property var target: null          // Shared::Source of the row
        property var groups: []            // sourceList.groupTargets(): { uuid, name, color, depth }
        readonly property bool inGroup: sideList.sources !== sourceList

        function openFor(source) {
            target = source;
            groups = sourceList.groupTargets(source.uuid);
            popup();
        }

        Menu {
            id: moveMenu
            title: qsTr("Move to group")
            MenuItem {
                text: qsTr("No other groups")
                enabled: false
                visible: rowMenu.groups.length === 0
                height: visible ? implicitHeight : 0
            }
            Instantiator {
                model: rowMenu.groups
                delegate: MenuItem {
                    text: "    ".repeat(modelData.depth) + modelData.name
                    onTriggered: sourceList.moveInto(rowMenu.target.uuid, modelData.uuid)
                }
                onObjectAdded: function (index, object) { moveMenu.insertItem(index + 1, object); }
                onObjectRemoved: function (index, object) { moveMenu.removeItem(object); }
            }
        }
        MenuItem {
            text: qsTr("New group with this source")
            onTriggered: {
                var group = sourceList.newGroupWith(rowMenu.target.uuid);
                if (group && group.data) {
                    applicationWindow.properiesbar.open(group, "qrc:/workspace/GroupInspector.qml");
                }
            }
        }
        MenuItem {
            text: qsTr("Move out of group")
            visible: rowMenu.inGroup
            height: visible ? implicitHeight : 0
            onTriggered: sourceList.moveOutOfGroup(rowMenu.target.uuid)
        }
    }

    section.property: sideList.nested ? "" : "section"
    section.criteria: ViewSection.FullString
    section.delegate: Item {
        width: sideList.width
        height: 28 + (topGap ? 14 : 4)
        readonly property bool topGap: {
            sourceModel.sectionCounts; // re-evaluate when sections change
            return sourceModel.sectionAt(0) !== section || sideList.headerItem.height > 0;
        }

        RowLayout {
            anchors.fill: parent
            anchors.topMargin: parent.topGap ? 14 : 0
            anchors.bottomMargin: 4
            SectionLabel {
                Layout.fillWidth: true
                text: section === "live" ? sideList.sectionTitles[section] :
                      (sideList.sectionTitles[section] || section) + " · " + (sourceModel.sectionCounts[section] || 0)
            }
            PanelButton {
                visible: section === "live" && sideList.showAdd
                implicitWidth: 28
                implicitHeight: 28
                text: "+"
                font.pixelSize: 16
                onClicked: sourceList.addMeasurement()
                ToolTip.visible: hovered
                ToolTip.delay: 600
                ToolTip.text: qsTr("Add measurement")
            }
        }
    }

    // keeps "Live measurements +" at the top while there are none
    header: Item {
        width: sideList.width
        height: visible ? 32 : 0
        visible: sideList.showAdd && !(sourceModel.sectionCounts["live"] > 0)
        RowLayout {
            anchors.fill: parent
            anchors.bottomMargin: 4
            SectionLabel {
                Layout.fillWidth: true
                text: sideList.sectionTitles["live"]
            }
            PanelButton {
                implicitWidth: 28
                implicitHeight: 28
                text: "+"
                font.pixelSize: 16
                onClicked: sourceList.addMeasurement()
                ToolTip.visible: hovered
                ToolTip.delay: 600
                ToolTip.text: qsTr("Add measurement")
            }
        }
    }
    clip: true
    delegate: Component {
        id: delegateComponent

        MouseArea {
            id: dragArea
            property bool held: false
            property int swipeStart: 0
            property var source: model.source
            readonly property string sectionName: model.section
            /// the list this row is in: rows only reorder within their own list
            readonly property var ownerView: sideList
            /// an expanded group's row is taller: hover only counts on its header
            readonly property bool rowHovered: containsMouse &&
                                               !(loaded.item && loaded.item.headerHeight && mouseY > loaded.item.headerHeight)
            readonly property bool isCard: loaded.item && loaded.item.isCard === true
            readonly property bool isRow: loaded.item && loaded.item.isRow === true
            // cards and rows show clone/delete on hover only, at the size and offset they ask for
            readonly property bool hoverActions: isCard || isRow
            readonly property int actionSize: loaded.item && loaded.item.actionSize ? loaded.item.actionSize :
                                                                                            (isCard ? 28 : 48)
            readonly property int actionsTop: loaded.item && loaded.item.actionsTopMargin !== undefined ?
                                                  loaded.item.actionsTopMargin : 0

            acceptedButtons: Qt.LeftButton | Qt.RightButton

            anchors {
                left: parent ? parent.left : delegateComponent.left
                right: parent ? parent.right : delegateComponent.right
            }

            height: content.height
            clip: true

            drag.target:    dragArea.held ? content : undefined
            drag.axis:      Drag.YAxis
            cursorShape:    Qt.PointingHandCursor
            hoverEnabled: true
            onPressAndHold: dragArea.held = true;
            onReleased: {
                //onClick open properties
                if (
                        loaded.status == Loader.Ready &&
                        loaded.item.dataModel &&
                        loaded.item.propertiesQml
                   ) {
                    applicationWindow.properiesbar.open(loaded.item.dataModel, loaded.item.propertiesQml);
                }
                //release drag
                if (dragArea.held) {
                    content.Drag.drop();
                    dragArea.held = false;
                    sourceModel.layoutChanged();
                }

                //swipe delete:
                if ((swipeStart - mouseX) / content.width >= 1) {
                    if (applicationWindow && applicationWindow.properiesbar.currentObject === dragArea.source) {
                        applicationWindow.properiesbar.reset();
                    }
                    sources.removeItem(dragArea.source.data.uuid);
                } else if ((swipeStart - mouseX) / content.width <= -0.5) {
                    content.opacity = 0;
                    content.height = 0;
                } else {
                    content.opacity = 1;
                }
            }
            onClicked: function (e) {
                if (sideList.currentIndex !== index && e.button === Qt.LeftButton) {
                    sideList.currentIndex = index;
                    sideList.forceActiveFocus();
                }
                if (e.button === Qt.RightButton) {
                    if (sideList.allowGrouping && dragArea.source && dragArea.source.data) {
                        rowMenu.openFor(dragArea.source);
                    } else if (sideList.currentIndex === index) {
                        sideList.currentIndex = -1
                    }
                }
            }

            onPressed: {
                swipeStart = mouseX;
            }
            onDoubleClicked: {
                if (
                    (
                        model.name === "Group"       ||
                        model.name === "RemoteGroup" ||
                        model.name === "Equalizer"
                    ) &&
                    source.data
                ) {
                    applicationWindow.dataSourceList.list.openGroup(source);
                }
            }

            onPositionChanged: {
                if (pressed) {
                    let opacity = 1 - Math.abs(mouseX - swipeStart) / content.width;
                    if (opacity > 0.6) opacity = 1.0;
                    content.opacity = opacity;
                }
            }

            Item {
                id: content
                anchors { left: parent.left; right: parent.right }
                height: loaded.height
                Drag.active: dragArea.held
                Drag.source: dragArea
                Drag.hotSpot.x: width / 2
                Drag.hotSpot.y: height / 2

                Loader {
                    id: loaded
                    property var modelData: dragArea.source
                    property bool modelHighlight: index == sideList.currentIndex
                    property bool modelHovered: dragArea.rowHovered
                    sourceComponent: {
                            switch(model.name) {
                                case "Measurement": return measurementDelegate;
                                case "Stored": return storedDelegate;
                                case "Union": return unionDelegate;
                                case "StandardLine": return standardLineDelegate;
                                case "Filter": return filterDelegate;
                                case "Equalizer": return equalizerDelegate;
                                case "Windowing": return windowingDelegate;
                                case "Group": return groupDelegate;

                                case "RemoteItem":
                                case "RemoteGroup":
                                case "RemoteStored":
                                case "RemoteMeasurement":
                                    return remoteItemDelegate;
                                default: console.log("unknow model " + model.name);return ;
                            }
                        }
                }

                states: State {
                    when: dragArea.held

                    ParentChange { target: content; parent: applicationWindow.dataSourceList }
                    AnchorChanges {
                        target: content
                        anchors { horizontalCenter: undefined; verticalCenter: undefined }
                    }
                }

                Button {
                    id: cloneButton
                    font.family: "Osm"
                    text: "\uf24d"
                    anchors.right: spacer.left
                    rightPadding: dragArea.isRow ? 0 : 4
                    leftPadding: dragArea.isRow ? 0 : 4
                    anchors.top: parent.top
                    anchors.topMargin: dragArea.isCard ? 9 : dragArea.actionsTop
                    implicitHeight: dragArea.hoverActions ? dragArea.actionSize : 48
                    implicitWidth: dragArea.hoverActions ? dragArea.actionSize : implicitContentWidth + leftPadding + rightPadding
                    topInset: dragArea.hoverActions ? 0 : 6
                    bottomInset: dragArea.hoverActions ? 0 : 6
                    // Material's vertical padding leaves no room for the glyph in a 24 px row button
                    topPadding: dragArea.isRow ? 0 : undefined
                    bottomPadding: dragArea.isRow ? 0 : undefined
                    opacity: dragArea.hoverActions && !dragArea.rowHovered ? 0 : 1
                    flat: true
                    font.pixelSize: dragArea.isRow ? 12 : 14
                    visible: (dragArea.source && dragArea.source.data ? dragArea.source.data.cloneable : false)
                    onClicked: {
                        sources.cloneItem(dragArea.source);
                    }
                    background: Rectangle {
                        color: "transparent"
                    }
                }

                Rectangle {
                    id: spacer
                    anchors {
                        top: parent.top
                        bottom: parent.bottom
                        right: deleteButton.left
                    }
                    width: dragArea.isRow ? 2 : 6
                    color: "transparent"
                }

                Button {
                    id: deleteButton
                    font.family: "Osm"
                    text: "\ue801"
                    anchors.right: parent.right
                    anchors.rightMargin: loaded.item && loaded.item.actionsRightMargin ? loaded.item.actionsRightMargin : 0
                    anchors.top: parent.top
                    anchors.topMargin: dragArea.isCard ? 9 : dragArea.actionsTop
                    implicitHeight: dragArea.hoverActions ? dragArea.actionSize : 48
                    implicitWidth: dragArea.hoverActions ? dragArea.actionSize : implicitContentWidth + leftPadding + rightPadding
                    topInset: dragArea.hoverActions ? 0 : 6
                    bottomInset: dragArea.hoverActions ? 0 : 6
                    // Material's vertical padding leaves no room for the glyph in a 24 px row button
                    topPadding: dragArea.isRow ? 0 : undefined
                    bottomPadding: dragArea.isRow ? 0 : undefined
                    opacity: dragArea.hoverActions && !dragArea.rowHovered ? 0 : 1
                    flat: true
                    font.pixelSize: dragArea.isRow ? 12 : 14
                    rightPadding: dragArea.isRow ? 0 : 4
                    leftPadding: dragArea.isRow ? 0 : 4
                    onClicked: {
                        applicationWindow.dialog.accepted.connect(deleteModel);
                        applicationWindow.dialog.rejected.connect(freeDialog);
                        applicationWindow.dialog.title = "Delete " + dragArea.source.data.name + "?";
                        applicationWindow.dialog.open();
                    }
                    function deleteModel() {
                        if (applicationWindow.properiesbar.currentObject === dragArea.source) {
                            applicationWindow.properiesbar.reset();
                        }
                        sources.removeItem(dragArea.source.data.uuid);
                        freeDialog();
                    }
                    function freeDialog() {
                        applicationWindow.dialog.accepted.disconnect(deleteModel);
                        applicationWindow.dialog.rejected.disconnect(freeDialog);
                    }
                    background: Rectangle {
                        color: "transparent"
                    }
                }

                ToolTip {
                    text: "delete source"
                    visible: deleteButton.hovered
                    y: bottomPadding - deleteButton.height
                    x: content.width - rightPadding - availableWidth - leftMargin - rightMargin
                }

                ToolTip {
                    text: "clone source"
                    visible: cloneButton.hovered
                    y: bottomPadding - cloneButton.height
                    x: content.width - rightPadding - availableWidth - leftMargin - rightMargin
                }
            }

            DropArea {
                anchors { fill: parent; margins: 0 }
                onEntered: {
                    if (dragArea.source.objectName === "Group") {
                        return;
                    }
                    // rows only move within their list and section; sections follow the source type
                    if (!drag.source || drag.source.ownerView !== sideList ||
                            drag.source.sectionName !== dragArea.sectionName) {
                        return;
                    }
                    sources.move(
                            sourceModel.listIndex(drag.source.DelegateModel.itemsIndex),
                            sourceModel.listIndex(dragArea.DelegateModel.itemsIndex))
                }
                onDropped: {
                    if (dragArea.source.objectName === "Group" && drag.source && drag.source.source) {
                        sourceList.moveInto(drag.source.source.uuid, dragArea.source.uuid);
                    }
                }
            }

            Behavior on height {
                NumberAnimation { duration:  200 }
            }
        }
    }

    Label {
        id: emptyLabel
        visible: sideList.emptyText.length > 0 && sideList.count === 0
        width: sideList.width
        topPadding: 8
        leftPadding: 4
        rightPadding: 4
        wrapMode: Text.WordWrap
        text: sideList.emptyText
        color: Theme.textFaint
        font.pixelSize: Theme.fontSizeSmall
    }

    ScrollIndicator.vertical: ScrollIndicator { visible: !sideList.nested }
    onCurrentIndexChanged: sources.selectedIndex = sourceModel.listIndex(currentIndex)
    currentIndex: -1
    highlight: Rectangle {
        z: 2
        border.color: sources.highlightColor
        border.width: 0.5
        // cards and rows draw their own selection
        visible: sources.selectedIndex >= 0 &&
                 !(sideList.currentItem && (sideList.currentItem.isCard || sideList.currentItem.isRow))
        color: "transparent"
    }

    Item {
        id: fakeTraget
        signal selectedChanged()
    }

    Connections {
        target: sources ? sources : fakeTraget
        function onSelectedChanged() {
            sideList.currentIndex = sourceModel.rowOf(sources.selectedIndex);
        }
    }

    Shortcut {
        enabled: !sideList.nested
        sequence: "Ctrl+5"
        onActivated: {
            sourceModel.layoutChanged();
        }
    }
}
