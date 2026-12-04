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
import SourceModel 1.0

/**
 * Inspector for a meter tile (replaces SPL/MeterProperties.qml).
 * dataObject: {"meter": MeterPlot, "grid": meter grid} as pushed by SPL/Meter.qml
 */
InspectorPage {
    id: page

    // types that have no dBFs/SPL scale, weighting, time, threshold or peak hold
    readonly property string meterType: page.dataObject.meter.type
    readonly property bool hasCurve: meterType !== "Time" &&
                                     meterType !== "THD+N" &&
                                     meterType !== "Gain" &&
                                     meterType !== "Delay"
    readonly property bool hasPeak: meterType !== "Time"  &&
                                    meterType !== "THD+N" &&
                                    meterType !== "Delay"

    PanelTitle {
        title: qsTr("Meter")
        subtitle: qsTr("Single level readout for one source.")
    }

    InspectorSection {
        title: qsTr("Source")

        FieldRow {
            label: qsTr("Source")
            TitledCombo {
                Layout.fillWidth: true
                tooltip: qsTr("show only this source")
                model: SourceModel {
                    unrollGroups: true
                    list: sourceList
                }
                currentIndex: {
                    model.indexOf(page.dataObject.meter.source)
                }
                textRole: "title"
                valueRole: "source"
                onCurrentIndexChanged: {
                    page.dataObject.meter.source = model.get(currentIndex);
                }
            }
        }
    }

    InspectorSection {
        title: qsTr("Measurement")

        FieldRow {
            label: qsTr("Type")
            DropDown {
                Layout.fillWidth: true
                model: page.dataObject.meter.availableTypes
                currentIndex: model.indexOf(page.dataObject.meter.type)
                onCurrentValueChanged: page.dataObject.meter.type = currentValue
                ToolTip.visible: hovered
                ToolTip.text: qsTr("type")
            }
        }
        FieldRow {
            label: qsTr("Scale")
            Segmented {
                Layout.fillWidth: true
                enabled: page.meterType !== "Time"  &&
                         page.meterType !== "THD+N" &&
                         page.meterType !== "Leq"   &&
                         page.meterType !== "Crest" &&
                         page.meterType !== "Gain"  &&
                         page.meterType !== "Delay"
                opacity: enabled ? 1 : 0.5
                model: ["dBFs", "SPL"]
                currentIndex: page.dataObject.meter.mode
                onActivated: page.dataObject.meter.mode = index
            }
        }
        FieldRow {
            label: qsTr("Weighting")
            DropDown {
                Layout.fillWidth: true
                enabled: page.hasCurve
                model: page.dataObject.meter.availableCurves
                currentIndex: model.indexOf(page.dataObject.meter.curve)
                onCurrentValueChanged: page.dataObject.meter.curve = currentValue
                ToolTip.visible: hovered
                ToolTip.text: qsTr("weighting")
            }
        }
        FieldRow {
            label: qsTr("Time")
            DropDown {
                Layout.fillWidth: true
                enabled: page.hasCurve
                model: page.dataObject.meter.availableTimes
                currentIndex: model.indexOf(page.dataObject.meter.time)
                onCurrentValueChanged: if (currentValue) { page.dataObject.meter.time = currentValue; }
                ToolTip.visible: hovered
                ToolTip.text: qsTr("integration time")
            }
        }
        FieldRow {
            label: qsTr("Threshold")
            FloatSpinBox {
                id: threshold
                Layout.fillWidth: true
                enabled: page.hasCurve
                min: -150
                max: 150
                step: 1.0
                units: "dB"
                value: page.dataObject.meter.threshold
                tooltiptext: qsTr("warning threshold")
                onValueChanged: page.dataObject.meter.threshold = value

                Connections {
                    target: page.dataObject.meter
                    function onThresholdChanged() {
                        threshold.value = page.dataObject.meter.threshold;
                    }
                }
            }
        }
    }

    InspectorSection {
        title: qsTr("Peak")

        CheckBox {
            text: qsTr("Hold peak")
            enabled: page.hasPeak
            checked: page.dataObject.meter.peakHold
            onToggled: page.dataObject.meter.peakHold = checked
            ToolTip.visible: hovered
            ToolTip.text: qsTr("hold on peak")
        }
        PanelButton {
            Layout.fillWidth: true
            text: qsTr("Reset peak")
            enabled: page.hasPeak
            onClicked: page.dataObject.meter.reset()
            ToolTip.visible: hovered
            ToolTip.text: qsTr("reset peak")
        }
    }

    InspectorSection {
        title: qsTr("Layout")

        FieldRow {
            label: qsTr("Rows")
            DropDown {
                Layout.fillWidth: true
                model: [1, 2, 3]
                currentIndex: page.dataObject.grid.model.rows - 1
                onCurrentIndexChanged: {
                    page.dataObject.grid.model.rows = currentIndex + 1;
                }
                ToolTip.visible: hovered
                ToolTip.text: qsTr("meter rows")
            }
        }
        FieldRow {
            label: qsTr("Columns")
            DropDown {
                Layout.fillWidth: true
                model: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
                currentIndex: page.dataObject.grid.model.columns - 1
                onCurrentIndexChanged: {
                    page.dataObject.grid.model.columns = currentIndex + 1;
                }
                ToolTip.visible: hovered
                ToolTip.text: qsTr("meter columns")
            }
        }
    }
}
