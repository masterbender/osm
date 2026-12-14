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

/// Key cap, e.g. "⌘K"
Rectangle {
    property alias text: label.text
    property bool framed: true
    implicitWidth: label.implicitWidth + (framed ? 12 : 0)
    implicitHeight: label.implicitHeight + (framed ? 4 : 0)
    radius: 4
    color: "transparent"
    border.width: framed ? 1 : 0
    border.color: Theme.borderStrong
    visible: text.length > 0

    Label {
        id: label
        anchors.centerIn: parent
        font.family: Theme.monoFamily
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.textMuted
    }
}
