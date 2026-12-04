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

/// Inspector for the RTA plot (replaces Plot/RTAProperties.qml).
InspectorPage {
    id: page

    PanelTitle {
        title: qsTr("RTA plot")
        subtitle: qsTr("Real-time spectrum of the visible sources.")
    }

    InspectorSection {
        title: qsTr("Scale")

        FieldRow {
            label: qsTr("Values in")
            Segmented {
                Layout.fillWidth: true
                model: ["dBfs", "SPL", qsTr("phons")]
                currentIndex: page.dataObject.scale
                onActivated: page.dataObject.scale = index
            }
        }
    }

    InspectorSection {
        title: qsTr("Rendering")

        FieldRow {
            label: qsTr("Render as")
            Segmented {
                id: mode
                // 0 - line, 1 - bars, 2 - lines (Chart::RTAPlot::Mode)
                property bool checkModePPO: false
                Layout.fillWidth: true
                model: [qsTr("Line"), qsTr("Bars"), qsTr("Lines")]
                currentIndex: page.dataObject.mode
                onActivated: page.dataObject.mode = index
                onCurrentIndexChanged: {
                    page.dataObject.mode = currentIndex;
                    if (checkModePPO) {
                        if (currentIndex === 1 /*bars*/ && page.dataObject.pointsPerOctave === 0) {
                            page.dataObject.pointsPerOctave = 12;
                        } else if (currentIndex === 0 /*line*/) {
                            page.dataObject.pointsPerOctave = 0;
                        }
                    }
                }
            }
        }
        FieldRow {
            visible: mode.currentIndex !== 2 /*lines*/
            label: qsTr("Resolution")
            TitledCombo {
                Layout.fillWidth: true
                title: qsTr("ppo")
                tooltip: qsTr("points per octave")
                model: [1, 3, 6, 12, 24, 48, "off"]
                currentIndex: {
                    model.indexOf(page.dataObject.pointsPerOctave ? page.dataObject.pointsPerOctave : "off")
                }
                onCurrentIndexChanged: {
                    page.dataObject.pointsPerOctave = model[currentIndex] === "off" ? 0 : model[currentIndex];
                    if (model[currentIndex] === "off" && page.dataObject.mode === 1 /*bars*/) {
                        page.dataObject.mode = 0;
                    }
                }
            }
        }
        CheckBox {
            text: qsTr("Hold peaks")
            visible: mode.currentIndex !== 0 /*line*/
            checked: page.dataObject.showPeaks
            onToggled: page.dataObject.showPeaks = checked
            ToolTip.visible: hovered
            ToolTip.text: qsTr("show peaks")
        }
    }

    // RTA uses integer spin boxes (Hz / dB) instead of the shared PlotAxesSection
    InspectorSection {
        id: axes
        title: qsTr("Axes")

        FieldRow {
            label: qsTr("X from")
            SelectableSpinBox {
                Layout.fillWidth: true
                value: page.dataObject.xmin
                onValueChanged: page.dataObject.xmin = value
                from: page.dataObject.xLowLimit
                to: page.dataObject.xHighLimit
                editable: true
                ToolTip.visible: hovered
                ToolTip.text: qsTr("x from")
                textFromValue: function(value, locale) {
                    return Number(value) + "Hz"
                }
                valueFromText: function(text, locale) {
                    return parseInt(text)
                }
            }
        }
        FieldRow {
            label: qsTr("X to")
            SelectableSpinBox {
                Layout.fillWidth: true
                value: page.dataObject.xmax
                onValueChanged: page.dataObject.xmax = value
                from: page.dataObject.xLowLimit
                to: page.dataObject.xHighLimit
                editable: true
                ToolTip.visible: hovered
                ToolTip.text: qsTr("x to")
                textFromValue: function(value, locale) {
                    return Number(value) + "Hz"
                }
                valueFromText: function(text, locale) {
                    return parseInt(text)
                }
            }
        }
        FieldRow {
            label: qsTr("Y from")
            SelectableSpinBox {
                id: ymin
                Layout.fillWidth: true
                value: page.dataObject.ymin
                onValueChanged: page.dataObject.ymin = value
                from: page.dataObject.yLowLimit
                to: page.dataObject.yHighLimit
                editable: true
                ToolTip.visible: hovered
                ToolTip.text: qsTr("y from")
                textFromValue: function(value, locale) {
                    return Number(value) + "dB"
                }
                valueFromText: function(text, locale) {
                    return parseInt(text)
                }
            }
        }
        FieldRow {
            label: qsTr("Y to")
            SelectableSpinBox {
                id: ymax
                Layout.fillWidth: true
                value: page.dataObject.ymax
                onValueChanged: page.dataObject.ymax = value
                from: page.dataObject.yLowLimit
                to: page.dataObject.yHighLimit
                editable: true
                ToolTip.visible: hovered
                ToolTip.text: qsTr("y to")
                textFromValue: function(value, locale) {
                    return Number(value) + "dB"
                }
                valueFromText: function(text, locale) {
                    return parseInt(text)
                }
            }
        }

        function onYLimitsChanged() {
            ymax.from  = page.dataObject.yLowLimit;
            ymax.to    = page.dataObject.yHighLimit;
            ymax.value = page.dataObject.ymax;
            ymin.from  = page.dataObject.yLowLimit;
            ymin.to    = page.dataObject.yHighLimit;
            ymin.value = page.dataObject.ymin;
        }

        Connections {
            target: page.dataObject
            function onYmaxChanged() {
                axes.onYLimitsChanged();
            }
            function onYminChanged() {
                axes.onYLimitsChanged();
            }
        }
    }

    PlotOutputSection {
        dataObject: page.dataObject
    }

    Component.onCompleted: {
        mode.checkModePPO = true;
    }
}
