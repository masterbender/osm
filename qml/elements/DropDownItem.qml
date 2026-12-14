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
 * Compact row for a DropDown popup.
 * `current` marks the selected entry; `highlighted` follows the keyboard/hover.
 */
ItemDelegate {
    id: control
    property bool current: false

    implicitHeight: 28
    leftPadding: 10
    rightPadding: 10
    topPadding: 0
    bottomPadding: 0
    hoverEnabled: true
    font.pixelSize: Theme.fontSize

    contentItem: Label {
        text: control.text
        font: control.font
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
        color: !control.enabled ? Theme.textFaint :
               control.current ? Theme.accent : Theme.text
        opacity: control.enabled ? 1 : 0.6
    }

    background: Rectangle {
        radius: Theme.radiusSmall
        color: control.down ? Theme.selected :
               (control.highlighted || control.hovered) && control.enabled ? Theme.hover : "transparent"
    }
}
