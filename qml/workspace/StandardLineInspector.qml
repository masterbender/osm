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
import QtQuick.Dialogs 1.2

import StandardLine 1.0
import SourceModel 1.0
import Measurement 1.0
import Theme 1.0
import "qrc:/elements"

/// Inspector for a standard line source (replaces source/StandardLineProperties.qml).
InspectorPage {
    id: page
    property var dataObjectData: dataObject.data

    SourceTitle {
        target: page.dataObject
        badge: qsTr("LINE")
    }

    InspectorSection {
        title: qsTr("Standard")

        FieldRow {
            label: qsTr("Curve")
            DropDown {
                id: modeSelect
                Layout.fillWidth: true
                model: page.dataObjectData.modes
                currentIndex: page.dataObjectData.mode
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Standard")
                onCurrentIndexChanged: page.dataObjectData.mode = currentIndex;
            }
        }

        FieldRow {
            label: qsTr("Loudness")
            visible: page.dataObjectData.mode === StandardLine.ELC

            SelectableSpinBox {
                Layout.fillWidth: true
                value: page.dataObjectData.loudness
                onValueChanged: page.dataObjectData.loudness = value
                from: 20
                to: 100
                editable: true
            }

            Label {
                text: qsTr("phon")
                color: Theme.textMuted
                font.pixelSize: Theme.fontSize
                horizontalAlignment: Text.AlignLeft
            }
        }
    }

    InspectorSection {
        title: qsTr("Transform")

        FieldRow {
            label: qsTr("Mode")
            DropDown {
                id: transformModeSelect
                Layout.fillWidth: true
                model: page.dataObjectData.transformModes
                currentIndex: page.dataObjectData.transformMode
                displayText: (page.dataObjectData.transformMode === Measurement.LFT ? "LTW" : (transformModeSelect.width > 120 ? "Power:" : "") + currentText)
                enabled: !page.dataObjectData.limited
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Transfrom mode")
                onCurrentIndexChanged: page.dataObjectData.transformMode = currentIndex;
            }
        }

        FieldRow {
            label: qsTr("Sample rate")
            DropDown {
                Layout.fillWidth: true
                model: [44100, 48000, 96000, 192000]
                currentIndex: model.indexOf(page.dataObjectData.sampleRate)
                onCurrentValueChanged: page.dataObjectData.sampleRate = currentValue;
                enabled: !page.dataObjectData.limited

                ToolTip.visible: hovered
                ToolTip.text: qsTr("Sample rate")
            }
        }
    }
}
