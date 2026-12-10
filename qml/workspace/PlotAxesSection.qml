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
import QtQuick.Layouts 1.15
import "qrc:/elements"

/**
 * Axis ranges of a plot (dataObject = chart plot): x from/to and optionally y from/to.
 * Keeps the spin boxes in sync when the plot is zoomed or panned with the mouse.
 */
InspectorSection {
    id: axes
    property var dataObject
    property bool showY: true
    property real yStep: 1
    property real xStep: 0.1
    property int xDecimals: 2
    property int yDecimals: 2
    /// display factor for y (value shown = stored value × yScale), e.g. the delay plots
    property real yScale: 1
    title: qsTr("Axes")

    FieldRow {
        label: qsTr("X from")
        FloatSpinBox {
            id: xminBox
            Layout.fillWidth: true
            min: axes.dataObject.xLowLimit
            max: axes.dataObject.xHighLimit
            value: axes.dataObject.xmin
            decimals: axes.xDecimals
            step: axes.xStep
            units: axes.dataObject.xLabel !== undefined ? axes.dataObject.xLabel : ""
            tooltiptext: qsTr("x from")
            onValueChanged: axes.dataObject.xmin = value
        }
    }
    FieldRow {
        label: qsTr("X to")
        FloatSpinBox {
            id: xmaxBox
            Layout.fillWidth: true
            min: axes.dataObject.xLowLimit
            max: axes.dataObject.xHighLimit
            value: axes.dataObject.xmax
            decimals: axes.xDecimals
            step: axes.xStep
            units: axes.dataObject.xLabel !== undefined ? axes.dataObject.xLabel : ""
            tooltiptext: qsTr("x to")
            onValueChanged: axes.dataObject.xmax = value
        }
    }
    FieldRow {
        visible: axes.showY
        label: qsTr("Y from")
        FloatSpinBox {
            id: yminBox
            Layout.fillWidth: true
            min: axes.showY ? axes.dataObject.yLowLimit : 0
            max: axes.showY ? axes.dataObject.yHighLimit : 0
            value: axes.showY ? axes.dataObject.ymin : 0
            step: axes.yStep
            decimals: axes.yDecimals
            scale: axes.yScale
            units: axes.showY && axes.dataObject.yLabel !== undefined ? axes.dataObject.yLabel : ""
            tooltiptext: qsTr("y from")
            onValueChanged: if (axes.showY) axes.dataObject.ymin = value
        }
    }
    FieldRow {
        visible: axes.showY
        label: qsTr("Y to")
        FloatSpinBox {
            id: ymaxBox
            Layout.fillWidth: true
            min: axes.showY ? axes.dataObject.yLowLimit : 0
            max: axes.showY ? axes.dataObject.yHighLimit : 0
            value: axes.showY ? axes.dataObject.ymax : 0
            step: axes.yStep
            decimals: axes.yDecimals
            scale: axes.yScale
            units: axes.showY && axes.dataObject.yLabel !== undefined ? axes.dataObject.yLabel : ""
            tooltiptext: qsTr("y to")
            onValueChanged: if (axes.showY) axes.dataObject.ymax = value
        }
    }

    Connections {
        target: axes.dataObject
        ignoreUnknownSignals: true
        function onXminChanged() { xminBox.value = axes.dataObject.xmin; }
        function onXmaxChanged() { xmaxBox.value = axes.dataObject.xmax; }
        function onYminChanged() { axes.syncY(); yminBox.value = axes.dataObject.ymin; }
        function onYmaxChanged() { axes.syncY(); ymaxBox.value = axes.dataObject.ymax; }
    }

    /// limits can change with the plot mode (e.g. dB / linear)
    function syncY() {
        if (!showY) {
            return;
        }
        yminBox.min = dataObject.yLowLimit;
        yminBox.max = dataObject.yHighLimit;
        ymaxBox.min = dataObject.yLowLimit;
        ymaxBox.max = dataObject.yHighLimit;
    }

    /// call after a mode change that changes y units, to refresh the unit text
    function refreshY() {
        syncY();
        yminBox.value += 0.1; yminBox.value -= 0.1;
        ymaxBox.value += 0.1; ymaxBox.value -= 0.1;
    }
}