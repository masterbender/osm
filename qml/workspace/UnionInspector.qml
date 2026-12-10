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

import SourceModel 1.0
import OpenSoundMeter 1.0
import Theme 1.0
import "qrc:/elements"

/// Inspector for a math (union) source (replaces source/UnionProperties.qml).
InspectorPage {
    id: page
    /// bumped when the union's sources change; the source rows read them through functions
    property int revision: 0

    Connections {
        target: page.dataObjectData
        function onModelChanged() { page.revision++; }
    }
    property var dataObjectData: dataObject.data

    SourceTitle {
        target: page.dataObject
        badge: qsTr("MATH")
        // a manual name must stop automatic naming
        onNameEdited: page.dataObjectData.autoName = false
    }

    InspectorSection {
        title: qsTr("Operation")

        FieldRow {
            label: qsTr("Operation")
            DropDown {
                Layout.fillWidth: true
                model: ["Summation", "Subtract", "Average", "Min", "Max", "Diff", "Apply"]
                currentIndex: page.dataObjectData.operation
                onActivated: {
                    page.dataObjectData.operation = currentIndex;
                    if (page.dataObjectData.operation === UnionSource.Apply) {
                        page.dataObjectData.type = UnionSource.Vector;
                    }
                }

                ToolTip.visible: hovered
                ToolTip.text: qsTr("Math operation")
            }
        }

        FieldRow {
            label: qsTr("Complex")
            Segmented {
                Layout.fillWidth: true
                model: ["Vector", "Polar", "dB", "Power"]
                currentIndex: page.dataObjectData.type
                onActivated: page.dataObjectData.type = index
                enabled: page.dataObjectData.operation !== UnionSource.Apply
                opacity: enabled ? 1 : 0.5

                ToolTip.visible: typeHover.hovered
                ToolTip.text: qsTr("Complex numbers behaviour")
                HoverHandler { id: typeHover }
            }
        }

        FieldRow {
            label: qsTr("Count")
            DropDown {
                id: countSelect
                Layout.fillWidth: true
                model: [2, 3, 4, 5, 6, 7, 8, 9, 10]
                currentIndex: page.dataObjectData.count - 2
                onActivated: page.dataObjectData.count = currentIndex + 2;
                displayText: currentIndex + 2

                ToolTip.visible: hovered
                ToolTip.text: qsTr("count")
            }
        }

        Hint {
            text: qsTr("Sources must have the same transform mode")
        }
    }

    InspectorSection {
        title: qsTr("Sources")

        Repeater {
            id: repeater
            model: countSelect.currentValue

            FieldRow {
                id: sourceRow
                readonly property int slot: index
                label: qsTr("Source %1").arg(index + 1)

                DropDown {
                    model: SourceModel {
                        id: sourceModel
                        addNone: (modelData > 1 ? true : false)
                        filter: page.dataObjectData.uuid
                        unrollGroups: true
                        noneTitle: "None"
                        list: sourceList
                    }
                    currentIndex: { page.revision; return model.indexOf(page.dataObjectData.getSourceId(sourceRow.slot)); }
                    textRole: "title"
                    valueRole: "source"
                    Layout.fillWidth: true
                    onActivated: {
                        page.dataObjectData.setSource(sourceRow.slot, model.getShared(index));
                        // a refused source (it would make a loop) goes back to the stored one
                        page.revision++;
                    }
                }
            }
        }
    }

    PanelButton {
        Layout.fillWidth: true
        Layout.topMargin: 4
        implicitHeight: 40
        variant: "primary"
        text: qsTr("Store")
        font.weight: Font.DemiBold
        onClicked: {
            var stored = page.dataObjectData.store();
            stored.data.active = true;
            sourceList.appendItem(stored, true);
        }
        ToolTip.visible: hovered
        ToolTip.text: qsTr("store current measurement")
    }
}
