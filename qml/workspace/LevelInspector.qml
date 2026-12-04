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

/// Inspector for the Level plot (replaces Plot/LevelProperties.qml).
InspectorPage {
    id: page

    PanelTitle {
        title: qsTr("Level plot")
        subtitle: qsTr("Level history of the visible sources over time.")
    }

    InspectorSection {
        title: qsTr("Level")

        FieldRow {
            label: qsTr("Type")
            DropDown {
                Layout.fillWidth: true
                model: page.dataObject.availableTypes
                currentIndex: model.indexOf(page.dataObject.type)
                onCurrentValueChanged: page.dataObject.type = currentValue
                ToolTip.visible: hovered
                ToolTip.text: qsTr("type")
            }
        }
        FieldRow {
            label: qsTr("Scale")
            Segmented {
                Layout.fillWidth: true
                enabled: page.dataObject.type === "RMS"
                opacity: enabled ? 1 : 0.5
                model: ["dBFs", "SPL"]
                currentIndex: page.dataObject.mode
                onActivated: page.dataObject.mode = index
            }
        }
        FieldRow {
            label: qsTr("Weighting")
            DropDown {
                Layout.fillWidth: true
                model: page.dataObject.availableCurves
                currentIndex: model.indexOf(page.dataObject.curve)
                onCurrentValueChanged: page.dataObject.curve = currentValue
                ToolTip.visible: hovered
                ToolTip.text: qsTr("weighting")
            }
        }
        FieldRow {
            label: qsTr("Time")
            DropDown {
                Layout.fillWidth: true
                model: page.dataObject.availableTimes
                currentIndex: model.indexOf(page.dataObject ? page.dataObject.time : "")
                onCurrentValueChanged: if (page.dataObject && currentValue) { page.dataObject.time = currentValue; }
                ToolTip.visible: hovered
                ToolTip.text: qsTr("time")
            }
        }
        CheckBox {
            text: qsTr("Pause")
            checked: page.dataObject.pause
            onToggled: page.dataObject.pause = checked
            ToolTip.visible: hovered
            ToolTip.text: qsTr("pause updating")
        }
    }

    PlotAxesSection {
        dataObject: page.dataObject
        yStep: 0.1
    }

    PlotOutputSection {
        dataObject: page.dataObject
    }
}
