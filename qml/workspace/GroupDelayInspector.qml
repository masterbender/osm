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
import Theme 1.0
import "qrc:/elements"

/// Inspector for the Group delay plot (replaces Plot/GroupDelayProperties.qml).
InspectorPage {
    id: page

    PanelTitle {
        title: qsTr("Group delay plot")
        subtitle: qsTr("Group delay of the visible sources.")
    }

    InspectorSection {
        title: qsTr("Scale")

        FieldRow {
            label: qsTr("Resolution")
            TitledCombo {
                Layout.fillWidth: true
                title: qsTr("ppo")
                tooltip: qsTr("points per octave")
                model: [1, 3, 6, 12, 24, 48]
                currentIndex: model.indexOf(page.dataObject.pointsPerOctave)
                onCurrentIndexChanged: page.dataObject.pointsPerOctave = model[currentIndex]
            }
        }
    }

    InspectorSection {
        title: qsTr("Coherence")

        CheckBox {
            id: coherence
            text: qsTr("Use coherence as transparency")
            checked: page.dataObject.coherence
            onToggled: page.dataObject.coherence = checked
        }
        FieldRow {
            visible: coherence.checked
            label: qsTr("Threshold")
            FloatSpinBox {
                Layout.fillWidth: true
                min: 0.0
                max: 1.0
                step: 0.05
                value: page.dataObject.coherenceThreshold
                tooltiptext: qsTr("coherence threshold")
                onValueChanged: page.dataObject.coherenceThreshold = value
            }
        }
    }

    // y is stored in radians and shown in ms (yScale): built here, the shared rows have no scale
    PlotAxesSection {
        id: axes
        dataObject: page.dataObject
        xDecimals: 0
        xStep: 1
        showY: false

        FieldRow {
            label: qsTr("Y from")
            FloatSpinBox {
                id: yminFloatBox
                Layout.fillWidth: true
                step: 1.0
                decimals: 0
                scale: page.dataObject.yScale
                min: page.dataObject.yLowLimit
                max: page.dataObject.yHighLimit
                value: page.dataObject.ymin
                units: page.dataObject.yLabel
                tooltiptext: qsTr("y from")
                onValueChanged: page.dataObject.ymin = value
            }
        }
        FieldRow {
            label: qsTr("Y to")
            FloatSpinBox {
                id: ymaxFloatBox
                Layout.fillWidth: true
                step: 1.0
                decimals: 0
                scale: page.dataObject.yScale
                min: page.dataObject.yLowLimit
                max: page.dataObject.yHighLimit
                value: page.dataObject.ymax
                units: page.dataObject.yLabel
                tooltiptext: qsTr("y to")
                onValueChanged: page.dataObject.ymax = value
            }
        }

        Connections {
            target: page.dataObject
            function onYminChanged() {
                yminFloatBox.value = page.dataObject.ymin;
            }
            function onYmaxChanged() {
                ymaxFloatBox.value = page.dataObject.ymax;
            }
        }
    }

    PlotOutputSection {
        dataObject: page.dataObject
    }
}
