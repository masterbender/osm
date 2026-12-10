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

import OpenSoundMeterModule 1.0
import Audio 1.0
import Theme 1.0
import "qrc:/elements"

/// Inspector for the signal generator (replaces GeneratorProperties.qml).
InspectorPage {
    id: page
    property var currentGenerator : (remoteClient.controlledGenerator && remoteClient.controlledGenerator.data ? remoteClient.controlledGenerator.data : generatorModel)

    PanelTitle {
        title: qsTr("Generator")
        subtitle: qsTr("Test signal for the local output or a remote generator.")
    }

    // --- target ------------------------------------------------------------
    InspectorSection {
        title: qsTr("Target")

        FieldRow {
            label: qsTr("Generator")
            DropDown {
                id: selectTarget
                Layout.fillWidth: true
                enabled: !page.currentGenerator.enabled
                model: remoteClient.generatorsList
                currentIndex: remoteClient.generatorsList.indexOf(
                              remoteClient.controlledGenerator && remoteClient.controlledGenerator.data ? remoteClient.controlledGenerator.data.host : "Local"
                            )
                onActivated: remoteClient.selectGenerator(currentValue)

                ToolTip.visible: hovered
                ToolTip.text: qsTr("Controlled generator")
            }
        }

        Hint {
            visible: !selectTarget.enabled
            text: qsTr("Stop the generator to switch to another one.")
        }
    }

    // --- signal ------------------------------------------------------------
    InspectorSection {
        title: qsTr("Signal")

        FieldRow {
            label: qsTr("Type")
            DropDown {
                id: typeSelect
                Layout.fillWidth: true
                currentIndex: page.currentGenerator.type
                model: generatorModel.types
                onActivated: page.currentGenerator.type = currentIndex

                ToolTip.visible: hovered
                ToolTip.text: qsTr("signal type")
            }
        }

        FieldRow {
            label: qsTr("Gain")
            SelectableSpinBox {
                id: gainSpinBox
                Layout.fillWidth: true
                value: page.currentGenerator.gain
                from: -140
                to: 0
                editable: true
                onValueModified: page.currentGenerator.gain = value
                textFromValue: function(value, locale) {
                    return Number(value) + "dB"
                }

                valueFromText: function(text, locale) {
                    return parseInt(text)
                }

                ToolTip.visible: hovered
                ToolTip.text: qsTr("gain")
            }
        }

        // sin frequency
        FieldRow {
            label: qsTr("Frequency")
            visible: typeSelect.currentText == 'Sin' || typeSelect.currentText == 'SinBurst'
            SelectableSpinBox {
                id: frequencySpinBox
                Layout.fillWidth: true
                value: page.currentGenerator.frequency
                from: 0
                to: 192000
                editable: true
                onValueModified: page.currentGenerator.frequency = value

                textFromValue: function(value, locale) {
                    return Number(value) + "Hz"
                }

                valueFromText: function(text, locale) {
                    return parseInt(text)
                }

                ToolTip.visible: hovered
                ToolTip.text: qsTr("frequency for sin")
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: typeSelect.currentText == 'Sin'
            spacing: 8

            PanelButton {
                id: octaveDown
                Layout.fillWidth: true
                text: qsTr("Octave Down")
                enabled: frequencySpinBox.value/2 >= frequencySpinBox.from
                onClicked: frequencySpinBox.value /= 2
            }

            PanelButton {
                id: octaveUp
                Layout.fillWidth: true
                text: qsTr("Octave Up")
                enabled: frequencySpinBox.value*2 <= frequencySpinBox.to
                onClicked: frequencySpinBox.value *= 2
            }
        }

        // sine sweep
        FieldRow {
            label: qsTr("Duration")
            visible: typeSelect.currentText == 'SineSweep';
            FloatSpinBox {
                Layout.fillWidth: true
                value: page.currentGenerator.duration
                from: 0.5
                to: 60
                units: "sec"
                onValueModified: page.currentGenerator.duration = value
                tooltiptext: qsTr("duration")
            }
        }

        FieldRow {
            label: qsTr("Start")
            visible: typeSelect.currentText == 'SineSweep';
            SelectableSpinBox {
                id: sinSweepStart
                Layout.fillWidth: true
                value: page.currentGenerator.startFrequency
                from: 20
                to: sinSweepEnd.value-1
                editable: true
                onValueModified: page.currentGenerator.startFrequency = value

                textFromValue: function(value, locale) {
                    return Number(value) + "Hz"
                }

                valueFromText: function(text, locale) {
                    return parseInt(text)
                }

                ToolTip.visible: hovered
                ToolTip.text: qsTr("Start frequency")
            }
        }

        FieldRow {
            label: qsTr("End")
            visible: typeSelect.currentText == 'SineSweep';
            SelectableSpinBox {
                id: sinSweepEnd
                Layout.fillWidth: true
                value: page.currentGenerator.endFrequency
                from: sinSweepStart.value+1
                to: 20000
                editable: true
                onValueModified: page.currentGenerator.endFrequency = value

                textFromValue: function(value, locale) {
                    return Number(value) + "Hz"
                }

                valueFromText: function(text, locale) {
                    return parseInt(text)
                }

                ToolTip.visible: hovered
                ToolTip.text: qsTr("End frequency")
            }
        }
    }

    // --- output ------------------------------------------------------------
    InspectorSection {
        title: qsTr("Output")

        FieldRow {
            label: qsTr("Device")
            DropDown {
                id: deviceSelect
                Layout.fillWidth: true
                model: DeviceModel {
                    id: deviceModel
                    scope: DeviceModel.OutputOnly
                }
                textRole: "name"
                valueRole: "id"
                enabled: selectTarget.currentIndex === 0

                /// bumped when the device list is rebuilt, so the index is looked up again
                property int devicesRevision: 0
                currentIndex: { devicesRevision; return model.indexOf(generatorModel.deviceId); }
                onActivated: generatorModel.deviceId = deviceModel.deviceId(index)
                onCurrentIndexChanged: deviceSelect.updateChannelNames()

                ToolTip.visible: hovered
                ToolTip.text: qsTr("audio output device")
                Connections {
                    target: deviceModel
                    function onModelReset() {
                        deviceSelect.devicesRevision++;
                        deviceSelect.updateChannelNames();
                    }
                }

                function updateChannelNames() {
                    selectChannels.list = model.channelNames(currentIndex);
                }
            }
        }

        FieldRow {
            label: qsTr("Channels")
            GeneratorChannelSelect {
                id: selectChannels
                Layout.fillWidth: true
                tooltip: qsTr("show only selected sources")
                dataObject: generatorModel
                enabled: selectTarget.currentIndex === 0
            }
        }

        PanelButton {
            Layout.fillWidth: true
            text: checked ? qsTr("Even channels inverted") : qsTr("Even channels normal")
            checkable: true
            enabled: selectTarget.currentIndex === 0
            checked: generatorModel.evenPolarity
            onToggled: page.currentGenerator.evenPolarity = checked

            ToolTip.visible: hovered
            ToolTip.text: qsTr("inverse polarity at even channels")
        }

        Hint {
            visible: selectTarget.currentIndex !== 0
            text: qsTr("Output device and channels are set on the remote host.")
        }
    }
}
