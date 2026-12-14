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
import Theme 1.0
import "qrc:/workspace"

/**
 * Group: the chevron expands it in place, with its sources indented below it (a nested
 * SourceLayout); › or a double click opens it on its own page. The colour line shows or hides
 * every source in it. SourceLayout keeps hover actions and clicks to the header row
 * (headerHeight).
 */
Item {
    id: group

    property var dataModel
    property bool highlight: false
    property bool hovered: false

    readonly property var dataModelData: dataModel ? dataModel.data : null
    readonly property string propertiesQml: "qrc:/workspace/GroupInspector.qml"
    readonly property bool isRow: true
    readonly property int actionSize: row.actionSize
    readonly property int actionsTopMargin: row.actionsTopMargin
    readonly property int actionsRightMargin: row.actionsRightMargin
    readonly property int headerHeight: row.height
    // remote groups have no expanded state: they only open on their own page
    readonly property bool expandable: dataModelData ? dataModelData.expanded !== undefined : false
    readonly property bool expanded: expandable && dataModelData.expanded

    width: parent ? parent.width : 0
    height: row.height + (members.item ? members.item.nestedHeight + 4 : 0)

    SourceRow {
        id: row
        width: parent.width
        dataModel: group.dataModel
        highlight: group.highlight
        hovered: group.hovered
        chartable: false
        propertiesQml: group.propertiesQml
        icon: ""
        drillable: true
        expandable: group.expandable
        expanded: group.expanded
        onExpandToggled: group.dataModelData.expanded = !group.expanded
        detail: group.dataModelData && group.dataModelData.sourceList ? group.dataModelData.sourceList.count : ""
    }

    // guide line in the group's colour along its sources
    Rectangle {
        visible: members.item !== null
        x: 14
        y: row.height
        width: 2
        radius: 1
        height: members.height
        color: row.sourceColor
        opacity: row.shown ? 0.6 : 0.25
    }

    Loader {
        id: members
        x: 22
        y: row.height
        width: parent.width - x
        height: item ? item.nestedHeight : 0
        // a hidden group hides all its sources on the plots
        opacity: row.shown ? 1 : 0.55
        active: group.expanded

        // by URL: SourceLayout uses this file, so a type reference here would be a cycle
        function load() {
            if (active && group.dataModelData) {
                setSource("qrc:/SourceLayout.qml", {
                    nested: true,
                    showAdd: false,
                    sources: group.dataModelData.sourceList,
                    emptyText: qsTr("Empty group. Right-click a source and choose Move to group.")
                });
            }
        }
        onActiveChanged: load()
        Component.onCompleted: load()
    }
}
