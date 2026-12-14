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
import QtQuick.Controls.Material 2.15
import QtQuick.Controls.Basic as Basic
import Theme 1.0

/**
 * Text field in the workspace style (Theme.controlHeight tall), matching the spin boxes.
 * `background: null` gives a bare field, e.g. for editable titles.
 * Built on the Basic TextField: Qt 6 Material floats the placeholder above the field once
 * there is text, the Basic one hides it, as Qt 5 did.
 */
Basic.TextField {
    id: control

    implicitWidth: 160
    implicitHeight: Theme.controlHeight
    leftPadding: 10
    rightPadding: 10
    topPadding: 0
    bottomPadding: 0
    // Material insets the background and reserves room below for its underline
    topInset: 0
    bottomInset: 0
    leftInset: 0
    rightInset: 0
    verticalAlignment: TextInput.AlignVCenter
    font.pixelSize: Theme.fontSize
    color: Theme.text
    placeholderTextColor: Theme.textFaint
    selectionColor: Theme.accent
    selectedTextColor: Theme.primaryText
    selectByMouse: true
    hoverEnabled: true
    Material.accent: Theme.accent

    background: Rectangle {
        radius: Theme.radius
        opacity: control.enabled ? 1 : 0.5
        color: control.activeFocus ? Theme.background : control.hovered ? Theme.hover : Theme.control
        border.width: 1
        border.color: control.activeFocus ? Theme.accent : Theme.borderStrong
    }
}
