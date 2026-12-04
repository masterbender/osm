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

/// Compact input level: "M ▬▬▬▬──── -18"
Row {
    id: control
    property string label
    property real level: -90    // dBFS
    property real peak: -90     // dBFS
    readonly property real fraction: Math.max(0, Math.min(1, (level + 60) / 60))
    readonly property real peakFraction: Math.max(0, Math.min(1, (peak + 60) / 60))
    readonly property color levelColor: peak > -3 ? Theme.danger : (peak > -12 ? Theme.warn : Theme.ok)

    spacing: 6
    height: 14

    Label {
        width: 14
        anchors.verticalCenter: parent.verticalCenter
        text: control.label
        font.family: Theme.monoFamily
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.textFaint
    }

    Rectangle {
        id: track
        width: control.width - 14 - 34 - control.spacing * 2
        height: 5
        radius: 3
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.selected
        clip: true

        Rectangle {
            width: track.width * control.fraction
            height: parent.height
            radius: 3
            color: control.levelColor
        }
        Rectangle {
            x: Math.max(0, track.width * control.peakFraction - width)
            width: 2
            height: parent.height
            color: control.levelColor
            visible: control.peakFraction > 0
        }
    }

    Label {
        width: 34
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        text: control.level > -90 ? Math.round(control.level) : "–∞"
        font.family: Theme.monoFamily
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.textFaint
    }
}
