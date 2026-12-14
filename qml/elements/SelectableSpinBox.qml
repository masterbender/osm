/**
 *  OSM
 *  Copyright (C) 2021  Pavel Smokotnin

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
 * Compact spin box in the workspace style (Theme.controlHeight tall).
 * The value is left-aligned; the up/down steppers are stacked on the right.
 * `indicators: false` hides the steppers. Focus selects the whole value.
 */
SpinBox {
    id: control
    property bool indicators: true
    readonly property int stepperWidth: indicators ? 18 : 0

    implicitWidth: 110
    implicitHeight: Theme.controlHeight
    leftPadding: 10
    rightPadding: stepperWidth + 6
    topPadding: 0
    bottomPadding: 0
    // Material insets the background by 6 px; the compact controls draw edge to edge
    topInset: 0
    bottomInset: 0
    leftInset: 0
    rightInset: 0
    spacing: 0
    font.pixelSize: Theme.fontSize
    hoverEnabled: true

    background: Rectangle {
        radius: Theme.radius
        opacity: control.enabled ? 1 : 0.5
        color: control.activeFocus ? Theme.background : control.hovered ? Theme.hover : Theme.control
        border.width: 1
        border.color: control.activeFocus ? Theme.accent : Theme.borderStrong
    }

    contentItem: TextInput {
        z: 2
        text: control.displayText
        font: control.font
        color: Theme.text
        opacity: control.enabled ? 1 : 0.5
        selectionColor: Theme.accent
        selectedTextColor: Theme.primaryText
        horizontalAlignment: Qt.AlignLeft
        verticalAlignment: Qt.AlignVCenter
        clip: width < implicitWidth
        selectByMouse: true
        readOnly: !control.editable
        validator: control.validator
        inputMethodHints: control.inputMethodHints
    }

    up.indicator: Item {
        x: control.width - width - 1
        y: 1
        width: control.stepperWidth
        height: control.height / 2 - 1
        visible: control.indicators
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: Theme.radiusSmall - 1
            color: control.up.pressed ? Theme.selected : control.up.hovered ? Theme.hover : "transparent"
        }
        Chevron {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 1
            width: 7
            height: 4
            up: true
            color: control.up.hovered ? Theme.text : Theme.textMuted
            opacity: enabled ? 1 : 0.4
        }
    }

    down.indicator: Item {
        x: control.width - width - 1
        y: control.height / 2
        width: control.stepperWidth
        height: control.height / 2 - 1
        visible: control.indicators
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: Theme.radiusSmall - 1
            color: control.down.pressed ? Theme.selected : control.down.hovered ? Theme.hover : "transparent"
        }
        Chevron {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -1
            width: 7
            height: 4
            color: control.down.hovered ? Theme.text : Theme.textMuted
            opacity: enabled ? 1 : 0.4
        }
    }

    onFocusChanged: {
        if (focus) {
            contentItem.selectAll();
        }
    }

    Connections {
        target: control.contentItem
        function onEditingFinished() {
            control.focus = false;
        }
    }
    Keys.onEscapePressed: {
        focus = false;
    }
    Keys.onReturnPressed: {
        focus = false;
    }
}
