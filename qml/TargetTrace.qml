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
import "workspace"

/**
 * Target curve in the sidebar: a "Target" heading and a compact row in the source-row style.
 * The colour line shows or hides the curve; a click opens its settings in the inspector.
 */
ColumnLayout {
    id: target
    readonly property bool inspected: applicationWindow.properiesbar.currentObject === targetTraceModel
    spacing: 4

    SectionLabel {
        Layout.leftMargin: 2
        Layout.topMargin: 4
        text: qsTr("Target")
    }

    Item {
        Layout.fillWidth: true
        implicitHeight: row.height

        // under the row: the colour-line toggle on top keeps its own clicks
        MouseArea {
            id: opener
            anchors.fill: parent
            onClicked: applicationWindow.properiesbar.open(targetTraceModel, "qrc:/workspace/TargetTraceInspector.qml")
        }

        SourceRow {
            id: row
            dataModelData: targetTraceModel
            title: qsTr("Target curve")
            detail: targetTraceModel.presets[targetTraceModel.preset] || ""
            reserveActions: false
            hovered: hover.hovered
            highlight: target.inspected
        }

        HoverHandler { id: hover }
    }
}
