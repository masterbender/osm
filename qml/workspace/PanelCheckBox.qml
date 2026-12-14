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
 * Check box in the workspace style: a 16 px box, filled with the text colour when checked
 * (a dash when partially checked), followed by the label.
 */
CheckBox {
    id: control

    implicitWidth: leftPadding + rightPadding + (text ? indicator.width + spacing + contentItem.implicitWidth : indicator.width)
    implicitHeight: Math.max(24, topPadding + bottomPadding + Math.max(indicator.height, contentItem.implicitHeight))
    padding: 0
    topPadding: 4
    bottomPadding: 4
    spacing: 8
    hoverEnabled: true
    font.pixelSize: Theme.fontSize

    indicator: Rectangle {
        id: box
        x: control.leftPadding
        y: control.topPadding + (control.availableHeight - height) / 2
        width: 16
        height: 16
        radius: 4
        opacity: control.enabled ? 1 : 0.5
        readonly property bool filled: control.checkState !== Qt.Unchecked
        color: filled ? Theme.primaryBackground : (control.hovered ? Theme.hover : Theme.control)
        border.width: control.visualFocus ? 2 : 1
        border.color: control.visualFocus ? Theme.accent :
                      filled ? Theme.primaryBackground :
                      control.hovered ? Theme.textFaint : Theme.borderStrong

        Canvas {
            id: mark
            anchors.fill: parent
            visible: box.filled
            property color strokeColor: Theme.primaryText
            property int markState: control.checkState
            onStrokeColorChanged: requestPaint()
            onMarkStateChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                ctx.strokeStyle = strokeColor;
                ctx.lineWidth = 2;
                ctx.lineCap = "round";
                ctx.lineJoin = "round";
                ctx.beginPath();
                if (markState === Qt.PartiallyChecked) {
                    ctx.moveTo(4.5, 8);
                    ctx.lineTo(11.5, 8);
                } else {
                    ctx.moveTo(4, 8.5);
                    ctx.lineTo(6.75, 11.25);
                    ctx.lineTo(12, 5);
                }
                ctx.stroke();
            }
        }
    }

    contentItem: Text {
        leftPadding: control.indicator.width + control.spacing
        text: control.text
        font: control.font
        color: Theme.text
        opacity: control.enabled ? 1 : 0.5
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: null
}
