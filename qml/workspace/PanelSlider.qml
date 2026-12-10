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

/**
 * Slider in the workspace style: a thin track filled up to the handle in `accentColor`.
 */
Slider {
    id: control
    property color accentColor: Theme.accent

    implicitWidth: 200
    implicitHeight: 24
    padding: 0
    leftPadding: 8
    rightPadding: 8
    hoverEnabled: true

    background: Item {
        x: control.leftPadding
        y: control.topPadding + (control.availableHeight - height) / 2
        width: control.availableWidth
        height: 4
        opacity: control.enabled ? 1 : 0.5

        Rectangle {
            anchors.fill: parent
            radius: 2
            color: Theme.selected
        }
        Rectangle {
            width: control.visualPosition * parent.width
            height: parent.height
            radius: 2
            color: control.accentColor
        }
    }

    handle: Rectangle {
        property real size: control.pressed ? 18 : control.hovered || control.visualFocus ? 16 : 14
        x: control.leftPadding + control.visualPosition * control.availableWidth - width / 2
        y: control.topPadding + (control.availableHeight - height) / 2
        width: size
        height: size
        radius: size / 2
        color: control.accentColor
        border.width: 2
        border.color: control.visualFocus ? Theme.text : Theme.raised
        opacity: control.enabled ? 1 : 0.5
        Behavior on size { NumberAnimation { duration: 80 } }
    }
}
