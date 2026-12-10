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

import OpenSoundMeter 1.0
import Measurement 1.0
import Theme 1.0
import "qrc:/elements"

/**
 * Inspector for a filter source (replaces source/FilterProperties.qml).
 * Also used for a single filter inside an equalizer (dataObjectData.limited).
 */
InspectorPage {
    id: page
    property var dataObjectData: page.dataObject.data

    // --- title -------------------------------------------------------------
    SourceTitle {
        target: page.dataObject
        badge: qsTr("FILTER")
        // a manual name must stop automatic naming
        onNameEdited: page.dataObjectData.autoName = false
    }

    // --- filter ------------------------------------------------------------
    InspectorSection {
        title: qsTr("Filter")

        FieldRow {
            label: qsTr("Type")
            DropDown {
                id: typeSelect
                Layout.fillWidth: true
                model: page.dataObjectData.types
                currentIndex: page.dataObjectData.type
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Filter type")
                onActivated: {
                    page.dataObjectData.type = index;
                    var orders = page.dataObjectData.orders;
                    if (orders.indexOf(page.dataObjectData.order) < 0) {
                        page.dataObjectData.order = orders[0];
                    }
                }
            }
        }

        FieldRow {
            label: qsTr("Order")
            DropDown {
                id: selectOrder
                Layout.fillWidth: true
                model: page.dataObjectData.orders
                currentIndex: model.indexOf(page.dataObjectData.order)
                onActivated: page.dataObjectData.order = currentValue;

                ToolTip.visible: hovered
                ToolTip.text: qsTr("order")
            }
        }

        FieldRow {
            label: qsTr("Frequency")
            FloatSpinBox {
                id: cornerFrequency
                Layout.fillWidth: true
                value: page.dataObjectData.cornerFrequency
                from: 1
                to: 96000
                decimals: 1
                step: 1
                units: "Hz"
                onValueModified: page.dataObjectData.cornerFrequency = value
                tooltiptext: qsTr("frequency")
            }
        }

        FieldRow {
            label: qsTr("Gain")
            visible: page.dataObjectData.gainAvailable
            FloatSpinBox {
                id: gainSpinBox
                Layout.fillWidth: true
                value: page.dataObjectData.gain
                from: -90
                to: 90
                decimals: 1
                step: 0.1
                units: "dB"
                onValueModified: page.dataObjectData.gain = value
                tooltiptext: qsTr("gain")
            }
        }

        FieldRow {
            label: qsTr("Q")
            visible: page.dataObjectData.qAvailable
            FloatSpinBox {
                id: qSpinBox
                Layout.fillWidth: true
                value: page.dataObjectData.q
                from: 0.1
                to: 20
                decimals: 2
                step: 0.1
                units: ""
                onValueModified: page.dataObjectData.q = value
                tooltiptext: qsTr("Q")
            }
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
                enabled: !page.dataObjectData.limited
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Transfrom mode")
                onActivated: page.dataObjectData.mode = currentIndex;
            }
        }

        FieldRow {
            label: qsTr("Sample rate")
            DropDown {
                Layout.fillWidth: true
                model: [44100, 48000, 96000, 192000]
                currentIndex: model.indexOf(page.dataObjectData.sampleRate)
                onActivated: page.dataObjectData.sampleRate = currentValue;
                enabled: !page.dataObjectData.limited
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Sample rate")
            }
        }

        Hint {
            visible: page.dataObjectData.limited
            text: qsTr("This filter is part of an equalizer: transform mode and sample rate follow the equalizer.")
        }
    }

    // --- output ------------------------------------------------------------
    InspectorSection {
        title: qsTr("Output")

        FieldRow {
            label: qsTr("Active")
            visible: page.dataObjectData.limited
            PanelButton {
                Layout.fillWidth: true
                text: checked ? qsTr("On") : qsTr("Off")
                checkable: true
                checked: page.dataObjectData.active
                onToggled: page.dataObjectData.active = checked
                ToolTip.visible: hovered
                ToolTip.text: qsTr("active")
            }
        }

        FieldRow {
            label: qsTr("Delay")
            visible: !page.dataObjectData.limited
            FloatSpinBox {
                id: delaySpinBox
                Layout.fillWidth: true
                value: page.dataObjectData.delay
                from: -100
                to: 100
                units: "ms"
                onValueModified: page.dataObjectData.delay = value
                tooltiptext: qsTr("adjust delay")
            }
        }

        PanelButton {
            Layout.fillWidth: true
            visible: !page.dataObjectData.limited
            text: checked ? qsTr("Polarity inverted") : qsTr("Polarity normal")
            checkable: true
            checked: page.dataObjectData.polarity
            onToggled: page.dataObjectData.polarity = checked
            ToolTip.visible: hovered
            ToolTip.text: qsTr("inverse polarity")
        }
    }

    // --- store -------------------------------------------------------------
    PanelButton {
        Layout.fillWidth: true
        Layout.topMargin: 4
        implicitHeight: 44
        variant: "primary"
        visible: !page.dataObjectData.limited
        text: qsTr("Store")
        font.weight: Font.DemiBold
        font.pixelSize: 14
        ToolTip.visible: hovered
        ToolTip.text: qsTr("store current measurement")

        onClicked: {
            var stored = page.dataObjectData.store();
            if (stored) {
                stored.data.active = true;
                sourceList.appendItem(stored, true);
            }
        }
    }
}
