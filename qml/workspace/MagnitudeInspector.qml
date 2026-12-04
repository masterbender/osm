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

/// Inspector for the Magnitude plot (replaces Plot/MagnitudeProperties.qml).
InspectorPage {
    id: page

    PanelTitle {
        title: qsTr("Magnitude plot")
        subtitle: qsTr("Transfer function magnitude of the visible sources.")
    }

    InspectorSection {
        title: qsTr("Scale")

        FieldRow {
            label: qsTr("Y axis")
            Segmented {
                id: mode
                Layout.fillWidth: true
                model: ["dB", qsTr("Linear"), qsTr("Impedance")]
                currentIndex: page.dataObject.mode
                onActivated: {
                    page.dataObject.mode = index;
                    axes.refreshY();
                }
            }
        }
        FieldRow {
            visible: page.dataObject.mode === 2
            label: qsTr("Sensor")
            FloatSpinBox {
                Layout.fillWidth: true
                min: 0.0
                max: 1000.0
                step: 1.0
                value: page.dataObject.sensor
                units: "Ohm"
                tooltiptext: qsTr("sensor resistance")
                onValueChanged: page.dataObject.sensor = value
            }
        }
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
        CheckBox {
            text: qsTr("Invert Y axis")
            checked: page.dataObject.invert
            onToggled: page.dataObject.invert = checked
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

    PlotAxesSection {
        id: axes
        dataObject: page.dataObject
    }

    PlotOutputSection {
        dataObject: page.dataObject
    }
}
