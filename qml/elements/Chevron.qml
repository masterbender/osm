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
import Theme 1.0

/// Small stroked chevron used by the compact controls. `up` flips it.
Canvas {
    id: chevron
    property bool up: false
    property color color: Theme.textMuted
    implicitWidth: 8
    implicitHeight: 5

    onColorChanged: requestPaint()
    onUpChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        var ctx = getContext("2d");
        ctx.reset();
        ctx.strokeStyle = color;
        ctx.lineWidth = 1.5;
        ctx.lineCap = "round";
        ctx.lineJoin = "round";
        var top = 1, bottom = height - 1;
        ctx.beginPath();
        ctx.moveTo(1, up ? bottom : top);
        ctx.lineTo(width / 2, up ? top : bottom);
        ctx.lineTo(width - 1, up ? bottom : top);
        ctx.stroke();
    }
}
