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

/// Inspector for the target curve (replaces TargetTraceProperties.qml).
InspectorPage {
    id: page
    /// bumped on every curve change; the point rows read the curve through functions
    property int revision: 0

    Connections {
        target: targetTraceModel
        function onChanged() { page.revision++; }
    }

    PanelTitle {
        title: qsTr("Target curve")
        subtitle: qsTr("Reference response drawn on the Magnitude and Spectrum plots.")
    }

    // --- curve -------------------------------------------------------------
    InspectorSection {
        title: qsTr("Curve")

        FieldRow {
            label: qsTr("Preset")
            DropDown {
                id: modeSelect
                Layout.fillWidth: true
                model: targetTraceModel.presets
                currentIndex: targetTraceModel.preset
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Preset")
                onActivated: targetTraceModel.preset = index
            }
        }

        FieldRow {
            label: qsTr("Width")
            FloatSpinBox {
                Layout.fillWidth: true
                value: targetTraceModel.width
                from: -20
                to: 20
                step: 0.1
                units: "dB"
                indicators: false
                onValueModified: targetTraceModel.width = value
                tooltiptext: qsTr("width")
            }
        }

        FieldRow {
            label: qsTr("SPL offset")
            FloatSpinBox {
                Layout.fillWidth: true
                value: targetTraceModel.offset
                from: 40
                to: 1400
                step: 0.1
                units: "dB"
                indicators: false
                onValueModified: targetTraceModel.offset = value
                tooltiptext: qsTr("SPL offset")
            }
        }
    }

    // --- points ------------------------------------------------------------
    InspectorSection {
        title: qsTr("Points")

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Item { Layout.preferredWidth: 20 }
            Label {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                text: qsTr("Frequency")
                color: Theme.textFaint
                font.pixelSize: 12
            }
            Label {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                text: qsTr("Gain")
                color: Theme.textFaint
                font.pixelSize: 12
            }
        }

        Repeater {
            model: { page.revision; return Math.min(targetTraceModel.size(), 7); }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Label {
                    Layout.preferredWidth: 20
                    text: index + 1
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontSize
                }

                FloatSpinBox {
                    id: frequency
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    value: { page.revision; return targetTraceModel.frequency(index); }
                    from: 20
                    to: 40000
                    step: 1
                    units: "Hz"
                    indicators: false
                    decimals: 0
                    onValueModified: targetTraceModel.setFrequency(index, value)
                    tooltiptext: qsTr("frequency " + (index + 1))
                }

                FloatSpinBox {
                    id: gain
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    value: { page.revision; return targetTraceModel.gain(index); }
                    from: -20
                    to: 20
                    step: 0.1
                    decimals: 1
                    units: "dB"
                    indicators: false
                    onValueModified: targetTraceModel.setGain( index , value)
                    tooltiptext: qsTr("gain " + (index + 1))
                }
            }
        }
    }
}
