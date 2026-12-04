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
import Theme 1.0
import "qrc:/elements"

/**
 * Inspector for a stored measurement (replaces source/StoredProperties.qml).
 * Also opened for remote stored items ("RemoteStored"): export is local only.
 */
InspectorPage {
    id: page
    property var dataObjectData: dataObject.data
    readonly property bool isLocal: dataObjectData.objectName === "Stored"
    property string saveas: "osm"

    SourceTitle {
        target: page.dataObject
        badge: page.isLocal ? qsTr("STORED") : qsTr("REMOTE")
    }

    InspectorSection {
        title: qsTr("Adjust")

        FieldRow {
            label: qsTr("Gain")
            FloatSpinBox {
                id: gainSpinBox
                Layout.fillWidth: true
                value: page.dataObjectData.gain
                from: -30
                to: 30
                units: "dB"
                onValueChanged: page.dataObjectData.gain = value
                tooltiptext: qsTr("adjust gain")
            }
        }

        FieldRow {
            label: qsTr("Delay")
            FloatSpinBox {
                id: delaySpinBox
                Layout.fillWidth: true
                value: page.dataObjectData.delay
                from: -100
                to: 100
                units: "ms"
                onValueChanged: page.dataObjectData.delay = value
                tooltiptext: qsTr("adjust delay")
            }
        }

        CheckBox {
            text: qsTr("Flip (inverse magnitude)")
            checked: page.dataObjectData.inverse
            onCheckedChanged: page.dataObjectData.inverse = checked
            ToolTip.visible: hovered
            ToolTip.text: qsTr("inverse magnitude data")
        }

        CheckBox {
            text: qsTr("Invert polarity (+/–)")
            checked: page.dataObjectData.polarity
            onCheckedChanged: page.dataObjectData.polarity = checked
            ToolTip.visible: hovered
            ToolTip.text: qsTr("inverse polarity")
        }

        CheckBox {
            text: qsTr("Ignore coherence (100%)")
            checked: page.dataObjectData.ignoreCoherence
            onCheckedChanged: page.dataObjectData.ignoreCoherence = checked
            ToolTip.visible: hovered
            ToolTip.text: qsTr("ignore coherence")
        }
    }

    InspectorSection {
        title: qsTr("Notes")

        ScrollView {
            id: scrollTextArea
            Layout.fillWidth: true
            Layout.preferredHeight: 120
            ScrollBar.vertical.policy: ScrollBar.AlwaysOn
            ScrollBar.vertical.interactive: false

            background: Rectangle {
                radius: Theme.radius
                color: Theme.control
                border.color: ta.activeFocus ? Theme.accent : Theme.borderStrong
                border.width: ta.activeFocus ? 2 : 1
            }

            TextArea {
                id: ta
                padding: 8
                placeholderText: qsTr("notes")
                text: page.dataObjectData.notes
                onTextChanged: page.dataObjectData.notes = text
                font.italic: true
                font.pixelSize: Theme.fontSize
                color: Theme.text
                wrapMode: TextEdit.WrapAnywhere
                selectByMouse: true
                background: null
                Keys.onEscapePressed: {
                    focus = false;
                }
            }
        }
    }

    InspectorSection {
        title: qsTr("Export")
        enabled: page.isLocal
        visible: page.isLocal

        DropDown {
            Layout.fillWidth: true
            displayText: qsTr("Save data as")
            model: ["osm", "cal", "txt", "csv", "frd", "wav"]

            onActivated: function() {
                page.saveas = currentText;
                fileDialog.open();
            }

            ToolTip.visible: hovered
            ToolTip.text: qsTr("export data")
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
                case "cal":
                    page.dataObjectData.saveCal(fileDialog.fileUrl);
                    break;
                case "txt":
                    page.dataObjectData.saveTXT(fileDialog.fileUrl);
                    break;
                case "csv":
                    page.dataObjectData.saveCSV(fileDialog.fileUrl);
                    break;
                case "frd":
                    page.dataObjectData.saveFRD(fileDialog.fileUrl);
                    break;
                case "wav":
                    page.dataObjectData.saveWAV(fileDialog.fileUrl);
                    break;
            }
        }
    }
}
