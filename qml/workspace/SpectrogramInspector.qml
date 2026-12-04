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

/// Inspector for the Spectrogram plot (replaces Plot/SpectrogramProperties.qml).
InspectorPage {
    id: page

    PanelTitle {
        title: qsTr("Spectrogram plot")
        subtitle: qsTr("Level over frequency and time for one source.")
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
                currentIndex: { page.dataObject.selected ? model.indexOf(page.dataObject.selected[0]) : -1 }
                textRole: "title"
                valueRole: "source"
                onCurrentIndexChanged: {
                    page.dataObject.selected = [model.get(currentIndex)];
                }
            }
        }
        CheckBox {
            text: qsTr("Pause")
            checked: !page.dataObject.active
            onToggled: page.dataObject.active = !checked
            ToolTip.visible: hovered
            ToolTip.text: qsTr("pause")
        }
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
                Component.onCompleted: {
                    currentIndex = model.indexOf(page.dataObject.pointsPerOctave);
                }
                currentIndex: model.indexOf(page.dataObject.pointsPerOctave);
                onCurrentIndexChanged: page.dataObject.pointsPerOctave = model[currentIndex];
            }
        }
    }

    InspectorSection {
        title: qsTr("Color range")

        FieldRow {
            label: qsTr("Min")
            Rectangle {
                Layout.preferredWidth: 10
                Layout.preferredHeight: 10
                radius: 2
                color: "#2196F3"
            }
            SelectableSpinBox {
                Layout.fillWidth: true
                value: page.dataObject.min
                onValueChanged: page.dataObject.min = value
                from: -140
                to: page.dataObject.mid - 1
                editable: true
                ToolTip.visible: hovered
                ToolTip.text: qsTr("min dB point")
                textFromValue: function(value, locale) {
                    return Number(value) + "dB"
                }
                valueFromText: function(text, locale) {
                    return parseInt(text)
                }
            }
        }
        FieldRow {
            label: qsTr("Mid")
            Rectangle {
                Layout.preferredWidth: 10
                Layout.preferredHeight: 10
                radius: 2
                color: "#8BC34A"
            }
            SelectableSpinBox {
                Layout.fillWidth: true
                value: page.dataObject.mid
                onValueChanged: page.dataObject.mid = value
                from: page.dataObject.min
                to: page.dataObject.max
                editable: true
                ToolTip.visible: hovered
                ToolTip.text: qsTr("mid dB point")
                textFromValue: function(value, locale) {
                    return Number(value) + "dB"
                }
                valueFromText: function(text, locale) {
                    return parseInt(text)
                }
            }
        }
        FieldRow {
            label: qsTr("Max")
            Rectangle {
                Layout.preferredWidth: 10
                Layout.preferredHeight: 10
                radius: 2
                color: "#F44336"
            }
            SelectableSpinBox {
                Layout.fillWidth: true
                value: page.dataObject.max
                onValueChanged: page.dataObject.max = value
                from: page.dataObject.mid + 1
                to: 20
                editable: true
                ToolTip.visible: hovered
                ToolTip.text: qsTr("max dB point")
                textFromValue: function(value, locale) {
                    return Number(value) + "dB"
                }
                valueFromText: function(text, locale) {
                    return parseInt(text)
                }
            }
        }
    }

    // Spectrogram uses integer spin boxes (Hz / s) instead of the shared PlotAxesSection
    InspectorSection {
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
                Layout.fillWidth: true
                value: page.dataObject.ymin
                onValueChanged: page.dataObject.ymin = value
                from: page.dataObject.yLowLimit
                to: page.dataObject.yHighLimit
                editable: true
                ToolTip.visible: hovered
                ToolTip.text: qsTr("y from")
                textFromValue: function(value, locale) {
                    return Number(value) + "s"
                }
                valueFromText: function(text, locale) {
                    return parseInt(text)
                }
            }
        }
        FieldRow {
            label: qsTr("Y to")
            SelectableSpinBox {
                Layout.fillWidth: true
                value: page.dataObject.ymax
                onValueChanged: page.dataObject.ymax = value
                from: page.dataObject.yLowLimit
                to: page.dataObject.yHighLimit
                editable: true
                ToolTip.visible: hovered
                ToolTip.text: qsTr("y to")
                textFromValue: function(value, locale) {
                    return Number(value) + "s"
                }
                valueFromText: function(text, locale) {
                    return parseInt(text)
                }
            }
        }
    }

    PlotOutputSection {
        dataObject: page.dataObject
        showSourceFilter: false
    }
}
