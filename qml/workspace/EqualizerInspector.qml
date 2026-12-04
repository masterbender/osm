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

import OpenSoundMeter 1.0
import Measurement 1.0
import Theme 1.0
import "qrc:/elements"

/// Inspector for an equalizer source (replaces source/EqualizerProperties.qml).
InspectorPage {
    id: page
    property var dataObjectData: page.dataObject.data
    property string saveas: "osm"

    SourceTitle {
        target: page.dataObject
        badge: qsTr("EQ")
    }

    // --- filters -----------------------------------------------------------
    InspectorSection {
        title: qsTr("Filters")

        FieldRow {
            label: qsTr("Count")
            SelectableSpinBox {
                Layout.fillWidth: true
                value: page.dataObjectData.size
                onValueChanged: page.dataObjectData.size = value
                from: 1
                to: 32
                editable: true

                ToolTip.visible: hovered
                ToolTip.text: qsTr("filter count")
            }
        }

        Hint {
            text: qsTr("Select the equalizer and drag its numbered points on the Magnitude plot. Click a point to edit that filter, double click to reset its gain and Q.")
        }
    }

    // --- analysis ----------------------------------------------------------
    InspectorSection {
        title: qsTr("Analysis")

        FieldRow {
            label: qsTr("Transform")
            DropDown {
                id: modeSelect
                Layout.fillWidth: true
                model: page.dataObjectData.modes
                currentIndex: page.dataObjectData.mode
                displayText: (page.dataObjectData.mode === Measurement.LFT ? "LTW" : (modeSelect.width > 120 ? "Power:" : "") + currentText)
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Transfrom mode")
                onCurrentIndexChanged: page.dataObjectData.mode = currentIndex;
            }
        }

        FieldRow {
            label: qsTr("Sample rate")
            DropDown {
                Layout.fillWidth: true
                model: [44100, 48000, 96000, 192000]
                currentIndex: model.indexOf(page.dataObjectData.sampleRate)
                onCurrentValueChanged: page.dataObjectData.sampleRate = currentValue;

                ToolTip.visible: hovered
                ToolTip.text: qsTr("Sample rate")
            }
        }
    }

    // --- export ------------------------------------------------------------
    InspectorSection {
        title: qsTr("Export")

        DropDown {
            Layout.fillWidth: true
            model: ["osm"]
            displayText: qsTr("Export to");

            ToolTip.visible: hovered
            ToolTip.text: qsTr("export data")

            onActivated: function() {
                page.saveas = currentText;
                fileDialog.open();
            }
        }
    }

    FileDialog {
        id: fileDialog
        selectExisting: false
        title: "Please choose a file's name"
        folder: (typeof shortcuts !== 'undefined' ? shortcuts.home : Filesystem.StandardFolder.Home)
        defaultSuffix: page.saveas
        onAccepted: {
            switch (page.saveas) {
                case "osm":
                    page.dataObjectData.save(fileDialog.fileUrl);
                    break;
            }
        }
    }
}
