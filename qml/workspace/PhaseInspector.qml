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

/// Inspector for the Phase plot (replaces Plot/PhaseProperties.qml).
InspectorPage {
    id: page

    PanelTitle {
        title: qsTr("Phase plot")
        subtitle: qsTr("Transfer function phase of the visible sources.")
    }

    InspectorSection {
        title: qsTr("Scale")

        FieldRow {
            label: qsTr("Period")
            Segmented {
                id: positivePeriod
                Layout.fillWidth: true
                model: ["±180º", "0..360º"]
                currentIndex: page.dataObject.positivePeriod ? 1 : 0
                onActivated: page.dataObject.positivePeriod = (index === 1)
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
                onActivated: page.dataObject.pointsPerOctave = model[currentIndex]
            }
        }
    }

    InspectorSection {
        title: qsTr("Coherence")

        PanelCheckBox {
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
                onValueModified: page.dataObject.coherenceThreshold = value
            }
        }
    }

    // the phase plot has no y range: its y axis is set by rotate and range
    PlotAxesSection {
        id: axes
        dataObject: page.dataObject
        xDecimals: 0
        xStep: 1
        showY: false

        FieldRow {
            label: qsTr("Rotate")
            SelectableSpinBox {
                id: rotate
                Layout.fillWidth: true
                value: page.dataObject.rotate
                // keep the stored angle in -180…180; the binding shows the wrapped value
                onValueModified: {
                    var v = value;
                    if (Math.abs(v) > 180) {
                        v -= Math.abs(v) / v * 360;
                    }
                    page.dataObject.rotate = v;
                }
                from: -360
                to: 360
                wrap: true
                editable: true

                ToolTip.visible: hovered
                ToolTip.text: qsTr("rotate")

                textFromValue: function(value, locale) {
                    if (page.dataObject.positivePeriod && value < 0) {
                        value += 360;
                    }
                    return Number(value) + "º";
                }

                // the text only redraws on a value change: step there and back.
                // increase()/decrease() keep the value binding and don't emit valueModified
                Connections {
                    target: page.dataObject
                    function onPositivePeriodChanged() {
                        rotate.increase();
                        rotate.decrease();
                    }
                }
                valueFromText: function(text, locale) {
                    return parseInt(text)
                }
            }
        }
        FieldRow {
            label: qsTr("Range")
            SelectableSpinBox {
                Layout.fillWidth: true
                value: page.dataObject.range
                onValueModified: page.dataObject.range = value
                from: 0
                to: 360
                editable: true

                ToolTip.visible: hovered
                ToolTip.text: qsTr("range")

                textFromValue: function(value, locale) {
                    return Number(value) + "º"
                }
                valueFromText: function(text, locale) {
                    return parseInt(text)
                }
            }
        }
    }

    PlotOutputSection {
        dataObject: page.dataObject
    }
}
