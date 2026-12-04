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

/// Inspector for the Coherence plot (replaces Plot/CoherenceProperties.qml).
InspectorPage {
    id: page

    PanelTitle {
        title: qsTr("Coherence plot")
        subtitle: qsTr("Coherence of the visible measurements.")
    }

    InspectorSection {
        title: qsTr("Scale")

        FieldRow {
            label: qsTr("Value")
            Segmented {
                Layout.fillWidth: true
                model: [qsTr("Normal"), qsTr("Squared"), "SNR"]
                currentIndex: page.dataObject.type
                // y limits and units follow through the plot's ymin/ymax/yLabel signals
                onActivated: page.dataObject.type = index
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
    }

    InspectorSection {
        title: qsTr("Threshold")

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            CheckBox {
                Layout.fillWidth: true
                text: qsTr("Show threshold line")
                checked: page.dataObject.showThreshold
                onToggled: page.dataObject.showThreshold = checked

                ToolTip.visible: hovered
                ToolTip.text: qsTr("show help line")
            }
            ColorPicker {
                id: colorPicker
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                Layout.rightMargin: 4

                onColorChanged: {
                    page.dataObject.thresholdColor = color
                }
                Component.onCompleted: {
                    colorPicker.color = page.dataObject.thresholdColor
                }
            }
        }
        FieldRow {
            label: qsTr("Level")
            FloatSpinBox {
                id: threshold
                Layout.fillWidth: true
                min: 0.0
                max: page.dataObject.ymax
                step: 0.05
                value: page.dataObject.threshold
                tooltiptext: qsTr("coherence threshold")
                onValueChanged: page.dataObject.threshold = value
            }
        }

        Connections {
            target: page.dataObject
            function onThresholdChanged() {
                threshold.value = page.dataObject.threshold;
            }
        }
    }

    PlotAxesSection {
        id: axes
        dataObject: page.dataObject
        xDecimals: 0
        xStep: 1
        yStep: 0.1
    }

    PlotOutputSection {
        dataObject: page.dataObject
    }
}
