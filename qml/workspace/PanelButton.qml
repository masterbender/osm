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
 * Flat button in the workspace style.
 * variant: "outline" (default), "primary" (inverted), "ghost", "dashed"
 */
AbstractButton {
    id: control
    property string variant: "outline"
    property color textColor: variant === "primary" ? Theme.primaryText :
                              (variant === "ghost" || variant === "dashed") && !checked ? Theme.textMuted : Theme.text
    property alias shortcutText: kbd.text
    property int radius: Theme.radius

    implicitHeight: Theme.controlHeight
    implicitWidth: row.implicitWidth + 24
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    font.pixelSize: Theme.fontSize

    background: Rectangle {
        radius: control.radius
        opacity: control.enabled ? 1 : 0.5
        color: {
            if (control.variant === "primary") {
                return control.down ? Qt.darker(Theme.primaryBackground, 1.15) : Theme.primaryBackground;
            }
            if (control.checked || control.down) {
                return Theme.selected;
            }
            if (control.hovered) {
                return Theme.hover;
            }
            return control.variant === "outline" ? Theme.control : "transparent";
        }
        border.width: control.variant === "primary" || control.variant === "ghost" ? 0 : 1
        border.color: control.variant === "dashed" ? Theme.borderDashed : Theme.borderStrong
        // Qt 5 has no dashed borders: draw the dashed variant with a Canvas
        Canvas {
            anchors.fill: parent
            visible: control.variant === "dashed"
            property color strokeColor: Theme.borderDashed
            onStrokeColorChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                ctx.strokeStyle = strokeColor;
                ctx.setLineDash([4, 3]);
                ctx.lineWidth = 1;
                ctx.beginPath();
                ctx.roundedRect(0.5, 0.5, width - 1, height - 1, control.radius, control.radius);
                ctx.stroke();
            }
        }
    }

    contentItem: Item {
        implicitWidth: row.implicitWidth
        implicitHeight: row.implicitHeight
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: control.text
                font: control.font
                color: control.textColor
                visible: text.length > 0
            }
            Kbd {
                id: kbd
                anchors.verticalCenter: parent.verticalCenter
                framed: false
            }
        }
    }
}
