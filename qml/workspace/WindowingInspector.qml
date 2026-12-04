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
import QtQuick.Controls.Material 2.12

import OpenSoundMeter 1.0
import SourceModel 1.0
import Theme 1.0
import "qrc:/elements"

/// Inspector for a windowing source (replaces source/WindowingProperties.qml).
InspectorPage {
    id: page
    property var dataObjectData: dataObject.data

    SourceTitle {
        target: page.dataObject
        badge: qsTr("WINDOW")
    }

    InspectorSection {
        title: qsTr("Input")

        FieldRow {
            label: qsTr("Source")
            DropDown {
                Layout.fillWidth: true
                model: SourceModel {
                    id: sourceModel
                    addNone: false
                    filter: page.dataObjectData.uuid
                    noneTitle: "None"
                    unrollGroups: true
                    list: sourceList
                }
                currentIndex: {
                    model.indexOf(page.dataObjectData.sourceId)
                }
                textRole: "title"
                valueRole: "source"
                onCurrentIndexChanged: {
                    page.dataObjectData.source = model.getShared(currentIndex);
                }
            }
        }

        FieldRow {
            label: qsTr("Domain")
            Segmented {
                id: domainSelect
                Layout.fillWidth: true
                model: [qsTr("Time"), qsTr("Frequency")]
                currentIndex: page.dataObjectData.domain
                onActivated: page.dataObjectData.domain = index
                ToolTip.visible: domainHover.hovered
                ToolTip.text: qsTr("Take data from")
                HoverHandler { id: domainHover }
            }
        }
    }

    InspectorSection {
        title: qsTr("Time window")
        visible: page.dataObjectData.domain === 0

        FieldRow {
            label: qsTr("Wide")
            FloatSpinBox {
                id: wideSpinBox
                Layout.fillWidth: true
                from: 0.1
                to: 10000
                units: "ms"
                value: page.dataObjectData.wide
                property bool completed: false
                onValueChanged: {if (completed) { page.dataObjectData.wide = value; } }
                tooltiptext: qsTr("Wide of Tukey window, ms")
                Connections {
                    target: page.dataObjectData
                    function onWideChanged() {
                        wideSpinBox.value = page.dataObjectData.wide;
                    }
                }
                Component.onCompleted: {
                    completed = true;
                    wideSpinBox.value = page.dataObjectData.wide;
                }
            }
        }

        FieldRow {
            label: qsTr("Offset")
            FloatSpinBox {
                id: offsetSpinBox
                Layout.fillWidth: true
                from: -2000
                to: 2000
                units: "ms"
                value: page.dataObjectData.offset
                onValueChanged: page.dataObjectData.offset = value
                tooltiptext: qsTr("offset zero point, ms")
            }
        }

        FieldRow {
            label: qsTr("Window")
            DropDown {
                id: windowSelect
                Layout.fillWidth: true
                model: page.dataObjectData.windows
                currentIndex: page.dataObjectData.window
                onCurrentIndexChanged: page.dataObjectData.window = currentIndex
                ToolTip.visible: hovered
                ToolTip.text: qsTr("window function")
            }
        }
    }

    InspectorSection {
        title: qsTr("Frequency range")
        visible: page.dataObjectData.domain === 1

        FieldRow {
            label: qsTr("Min")
            FloatSpinBox {
                Layout.fillWidth: true
                value: page.dataObjectData.minFrequency
                from: 0
                to: 96000
                decimals: 1
                step: 1
                units: "Hz"
                onValueChanged: page.dataObjectData.minFrequency = value
                tooltiptext: qsTr("min frequency")
            }
        }

        FieldRow {
            label: qsTr("Max")
            FloatSpinBox {
                Layout.fillWidth: true
                value: page.dataObjectData.maxFrequency
                from: 0
                to: 96000
                decimals: 1
                step: 1
                units: "Hz"
                onValueChanged: page.dataObjectData.maxFrequency = value
                tooltiptext: qsTr("max frequency")
            }
        }
    }

    InspectorSection {
        title: qsTr("Transform")

        FieldRow {
            label: qsTr("Mode")
            DropDown {
                id: modeSelect
                Layout.fillWidth: true
                model: [
                    { text: "FFT 8",  enabled: true },
                    { text: "FFT 9",  enabled: true },
                    { text: "FFT 10", enabled: true },
                    { text: "FFT 11", enabled: true },
                    { text: "FFT 12", enabled: true },
                    { text: "FFT 13", enabled: true },
                    { text: "FFT 14", enabled: true },
                    { text: "FFT 15", enabled: true },
                    { text: "FFT 16", enabled: true },

                    { text: "LTW 1", enabled: page.dataObjectData.domain === 0 },
                    { text: "LTW 2", enabled: page.dataObjectData.domain === 0 },
                    { text: "LTW 3", enabled: page.dataObjectData.domain === 0 },
                ]
                textRole: "text"
                delegate: MenuItem {
                    width: ListView.view.width
                    text: modelData[modeSelect.textRole]
                    enabled: modelData["enabled"]
                    Material.foreground: modeSelect.currentIndex === index ? ListView.view.contentItem.Material.accent : ListView.view.contentItem.Material.foreground
                    highlighted: modeSelect.highlightedIndex === index
                    hoverEnabled: modeSelect.hoverEnabled
                }

                currentIndex: page.dataObjectData.mode
                onCurrentIndexChanged: page.dataObjectData.mode = currentIndex;
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Transfrom mode")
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
        ToolTip.text: qsTr("store current result")
    }
}
