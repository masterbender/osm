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
import QtQuick.Layouts 1.15
import Theme 1.0

/**
 * Compact row in the source list (stored traces, math, filters, EQ, windowing, groups, remote).
 * The colour line toggles visibility on the plots. SourceLayout overlays the clone and
 * delete buttons on hover and reads actionsTopMargin/actionSize/actionsRightMargin for them.
 */
Item {
    id: row

    property var dataModel
    property var dataModelData: dataModel ? dataModel.data : null
    property bool chartable: true
    property bool highlight: false
    property bool hovered: false
    property string propertiesQml

    property string icon: ""            // glyph from the "Osm" icon font, shown before the name
    property string detail: ""          // short muted text after the name
    property bool drillable: false      // shows › to open the item's own source list
    property bool expandable: false     // shows a chevron that expands the row in place
    property bool expanded: false
    signal expandToggled()
    property string title: dataModelData ? dataModelData.name : ""
    /// keep room on hover for the clone and delete buttons SourceLayout overlays
    property bool reserveActions: true
    default property alias trailing: trailingRow.data

    readonly property bool isRow: true
    readonly property int actionSize: 24
    readonly property int actionsTopMargin: (height - 2 - actionSize) / 2
    readonly property int actionsRightMargin: drillable ? 30 : 4

    readonly property bool shown: dataModelData ? dataModelData.active : false
    readonly property color sourceColor: dataModelData ? dataModelData.color : Theme.borderDashed

    height: 34
    width: parent ? parent.width : 0

    Rectangle {
        anchors.fill: parent
        anchors.bottomMargin: 2
        radius: Theme.radius
        color: row.highlight ? Theme.hover : row.hovered ? Theme.raised : "transparent"
        border.width: row.highlight ? 1 : 0
        border.color: row.sourceColor

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 2
            // leave room for the hover buttons (clone, delete) and the › button
            anchors.rightMargin: row.hovered && row.reserveActions ? row.actionsRightMargin + 2 * row.actionSize + 10 :
                                                                     (row.drillable ? 30 : 8)
            spacing: 6

            AbstractButton {
                id: chevron
                visible: row.expandable
                implicitWidth: 16
                implicitHeight: 24
                hoverEnabled: true
                onClicked: row.expandToggled()
                ToolTip.visible: hovered
                ToolTip.delay: 600
                ToolTip.text: row.expanded ? qsTr("Collapse") : qsTr("Expand")
                background: Rectangle {
                    radius: Theme.radiusSmall
                    color: chevron.hovered ? Theme.selected : "transparent"
                }
                contentItem: Label {
                    text: "›"
                    rotation: row.expanded ? 90 : 0
                    font.pixelSize: 15
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    color: Theme.textMuted
                    Behavior on rotation { NumberAnimation { duration: 120 } }
                }
            }

            AbstractButton {
                id: toggle
                implicitWidth: 26
                implicitHeight: 24
                hoverEnabled: true
                onClicked: if (row.dataModelData) row.dataModelData.active = !row.dataModelData.active
                ToolTip.visible: hovered
                ToolTip.delay: 600
                ToolTip.text: row.shown ? qsTr("Hide from plots") : qsTr("Show on plots")
                background: Rectangle {
                    radius: Theme.radiusSmall
                    color: toggle.hovered ? Theme.selected : "transparent"
                }
                contentItem: Item {
                    Rectangle {
                        anchors.centerIn: parent
                        width: 14
                        height: 3
                        radius: 1.5
                        color: row.shown ? row.sourceColor : Theme.borderDashed
                    }
                }
            }

            Label {
                visible: row.icon.length > 0
                text: row.icon
                font.family: "Osm"
                font.pixelSize: 12
                color: Theme.textMuted
            }

            Label {
                Layout.fillWidth: true
                text: row.title
                elide: Text.ElideRight
                font.pixelSize: Theme.fontSize
                color: row.shown ? Theme.text : Theme.textMuted
            }

            Label {
                // hidden when the name already says it (auto-named sources)
                visible: row.detail.length > 0 && String(row.title).indexOf(row.detail) < 0
                Layout.maximumWidth: row.width * 0.45
                text: row.detail
                elide: Text.ElideRight
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textFaint
            }

            RowLayout {
                id: trailingRow
                spacing: 3
                visible: children.length > 0 && !(row.hovered && row.reserveActions)
            }
        }

        AbstractButton {
            id: drill
            visible: row.drillable
            anchors.right: parent.right
            anchors.rightMargin: 3
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: 24
            implicitHeight: 24
            hoverEnabled: true
            onClicked: applicationWindow.dataSourceList.list.openGroup(row.dataModel)
            ToolTip.visible: hovered
            ToolTip.delay: 600
            ToolTip.text: qsTr("Open")
            background: Rectangle {
                radius: Theme.radiusSmall
                color: drill.hovered ? Theme.selected : "transparent"
            }
            contentItem: Label {
                text: "›"
                font.pixelSize: 16
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Theme.textMuted
            }
        }
    }
}
