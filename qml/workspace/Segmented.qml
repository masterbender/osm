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
import Theme 1.0

/// Segmented control: one of `model` (list of strings) is active.
Rectangle {
    id: control
    property var model: []
    property int currentIndex: -1
    signal activated(int index)

    implicitHeight: Theme.controlHeight
    implicitWidth: 200
    radius: Theme.radius
    color: Theme.control
    border.color: Theme.borderStrong
    border.width: 1

    Row {
        id: row
        anchors.fill: parent
        anchors.margins: 2
        spacing: 2

        Repeater {
            model: control.model
            delegate: AbstractButton {
                id: segment
                readonly property bool active: index === control.currentIndex
                width: (row.width - row.spacing * (control.model.length - 1)) / Math.max(1, control.model.length)
                height: row.height
                hoverEnabled: true
                onClicked: control.activated(index)

                background: Rectangle {
                    radius: Theme.radiusSmall
                    color: segment.active ? Theme.primaryBackground : (segment.hovered ? Theme.hover : "transparent")
                }
                contentItem: Label {
                    text: modelData
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    font.pixelSize: 12
                    font.weight: segment.active ? Font.DemiBold : Font.Normal
                    color: segment.active ? Theme.primaryText : Theme.textSecondary
                }
            }
        }
    }
}
