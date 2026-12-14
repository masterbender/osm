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
import QtCore
import QtQuick.Dialogs

import OpenSoundMeter 1.0
import Measurement 1.0
import Audio 1.0
import Theme 1.0
import "qrc:/elements"
import "qrc:/workspace/Channels.js" as Channels

/**
 * Vertical properties panel for a measurement (replaces source/MeasurementProperties.qml
 * in the workspace inspector). Works for local and remote measurements.
 */
Flickable {
    id: inspector
    property var dataObject                         // Shared::Source
    property var dataObjectData: dataObject.data
    readonly property bool isLocal: dataObjectData.objectName === "Measurement"
    readonly property real msPerSample: 1000 / Math.max(1, dataObjectData.sampleRate)
    readonly property real estimatedMs: dataObjectData.estimated * msPerSample
    readonly property real estimatedDeltaMs: dataObjectData.estimatedDelta * msPerSample
    readonly property int labelWidth: 92

    contentHeight: column.implicitHeight + 28
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollIndicator.vertical: ScrollIndicator {}

    // resolution labels for Meta::Measurement::Mode names ("10" ... "16", "LTW")
    readonly property var modeLabels: ({ "10": "1K", "11": "2K", "12": "4K", "13": "8K",
                                         "14": "16K", "15": "32K", "16": "64K", "LTW": "LTW" })

    component FieldLabel: Label {
        Layout.preferredWidth: inspector.labelWidth
        color: Theme.textMuted
        font.pixelSize: Theme.fontSize
        elide: Text.ElideRight
    }

    component Hint: Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        color: Theme.textFaint
        font.pixelSize: 12
        lineHeight: 1.15
    }

    ColumnLayout {
        id: column
        x: 14
        y: 14
        width: inspector.width - 28
        spacing: 18

        // --- title ---------------------------------------------------------
        RowLayout {
            Layout.fillWidth: true
            Layout.rightMargin: 30      // room for the inspector's close button
            spacing: 10

            ColorPicker {
                Layout.preferredWidth: 16
                Layout.preferredHeight: 16
                color: dataObjectData.color
                onColorChanged: dataObjectData.color = color
                ToolTip.visible: hoverName.hovered
                ToolTip.text: qsTr("series color · right click for next color")
                HoverHandler { id: hoverName }
            }

            NameField {
                Layout.fillWidth: true
                target: inspector.dataObject
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.DemiBold
                background: null
                leftPadding: 0
            }

            Label {
                text: !inspector.isLocal ? qsTr("REMOTE") : (dataObjectData.active ? qsTr("LIVE") : qsTr("OFF"))
                color: dataObjectData.active ? Theme.ok : Theme.textMuted
                font.pixelSize: Theme.fontSizeSmall
                leftPadding: 7; rightPadding: 7; topPadding: 3; bottomPadding: 3
                background: Rectangle {
                    radius: Theme.radiusSmall
                    color: "transparent"
                    border.color: dataObjectData.active ? Theme.okBorder : Theme.borderStrong
                }
            }
        }

        // --- input ---------------------------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            SectionLabel { text: qsTr("Input") }

            RowLayout {
                Layout.fillWidth: true
                FieldLabel { text: qsTr("Device") }
                DropDown {
                    id: deviceSelect
                    Layout.fillWidth: true
                    enabled: inspector.isLocal
                    /// bumped when the device list is rebuilt, so the index is looked up again
                    property int devicesRevision: 0
                    model: DeviceModel {
                        id: deviceModel
                        scope: DeviceModel.InputOnly
                    }
                    textRole: "name"
                    valueRole: "id"
                    currentIndex: { devicesRevision; return model.indexOf(dataObjectData.deviceId); }
                    onActivated: dataObjectData.deviceId = deviceModel.deviceId(index)
                    onCurrentIndexChanged: inspector.updateChannels()
                    Connections {
                        target: deviceModel
                        function onModelReset() {
                            deviceSelect.devicesRevision++;
                            inspector.updateChannels();
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                FieldLabel { text: qsTr("Measurement") }
                DropDown {
                    id: measurementChannel
                    Layout.fillWidth: true
                    enabled: inspector.isLocal
                    // only a user choice writes the channel: replacing the model resets
                    // currentIndex, which must not overwrite the stored channel
                    onActivated: dataObjectData.dataChanel = Channels.channelAt(count, index)
                    displayText: currentIndex >= 0 ? currentText : inspector.missingChannelText(dataObjectData.dataChanel)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                FieldLabel { text: qsTr("Reference") }
                DropDown {
                    id: referenceChannel
                    Layout.fillWidth: true
                    enabled: inspector.isLocal
                    onActivated: dataObjectData.referenceChanel = Channels.channelAt(count, index)
                    displayText: currentIndex >= 0 ? currentText : inspector.missingChannelText(dataObjectData.referenceChanel)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                FieldLabel { text: qsTr("Input filter") }
                DropDown {
                    Layout.fillWidth: true
                    model: dataObjectData.inputFilters
                    currentIndex: dataObjectData.inputFilter
                    onActivated: dataObjectData.inputFilter = currentIndex
                    ToolTip.visible: hovered
                    ToolTip.delay: 600
                    ToolTip.text: qsTr("filter applied to the measurement input")
                }
            }

            RowLayout {
                Layout.fillWidth: true
                FieldLabel { text: qsTr("Calibration") }
                PanelCheckBox {
                    id: calibrateOn
                    enabled: inspector.isLocal
                    text: qsTr("apply")
                    checked: inspector.isLocal ? dataObjectData.calibration : false
                    /// show the stored state again (e.g. after the file dialog was cancelled)
                    function restore() {
                        checked = Qt.binding(function() { return inspector.isLocal ? dataObjectData.calibration : false; });
                    }
                    onToggled: {
                        if (checked && !dataObjectData.calibrationLoaded) {
                            calibrationDialog.open();
                        } else {
                            dataObjectData.calibration = checked;
                        }
                    }
                }
                Item { Layout.fillWidth: true }
                PanelButton {
                    enabled: inspector.isLocal
                    text: qsTr("Load…")
                    onClicked: calibrationDialog.open()
                }
                FileDialog {
                    id: calibrationDialog
                    fileMode: FileDialog.OpenFile
                    title: qsTr("Choose a calibration file")
                    currentFolder: StandardPaths.writableLocation(StandardPaths.HomeLocation)
                    onAccepted: {
                        dataObjectData.calibration = dataObjectData.loadCalibrationFile(calibrationDialog.selectedFile);
                        calibrateOn.restore();
                    }
                    onRejected: calibrateOn.restore()
                }
            }
        }

        // --- analysis ------------------------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8
            SectionLabel { text: qsTr("Analysis") }

            Label { text: qsTr("Resolution"); color: Theme.textMuted; font.pixelSize: Theme.fontSize }
            Segmented {
                Layout.fillWidth: true
                model: Array.prototype.map.call(dataObjectData.modes, function (m) { return inspector.modeLabels[m] || m; })
                currentIndex: dataObjectData.mode
                onActivated: dataObjectData.mode = index
            }
            Hint {
                text: {
                    var name = dataObjectData.modes[dataObjectData.mode];
                    if (name === "LTW") {
                        return qsTr("Log-time window: several FFT sizes combined for roughly constant resolution per octave.");
                    }
                    var points = Math.pow(2, Number(name));
                    var bin = dataObjectData.sampleRate / points;
                    return qsTr("Fixed FFT, %1 points: %2 Hz bins at %3 kHz.")
                        .arg(inspector.modeLabels[name] || points)
                        .arg(Number(bin).toLocaleString(Qt.locale(), 'f', 2))
                        .arg(Number(dataObjectData.sampleRate / 1000).toLocaleString(Qt.locale(), 'f', 1));
                }
            }

            Label { text: qsTr("Averaging"); color: Theme.textMuted; font.pixelSize: Theme.fontSize; Layout.topMargin: 4 }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Segmented {
                    Layout.fillWidth: true
                    model: [qsTr("Off"), "LPF", "FIFO"]
                    currentIndex: dataObjectData.averageType
                    onActivated: dataObjectData.averageType = index
                }
                SelectableSpinBox {
                    Layout.preferredWidth: 110
                    visible: dataObjectData.averageType === Measurement.FIFO
                    value: dataObjectData.average
                    from: 1
                    to: 100
                    editable: true
                    onValueModified: dataObjectData.average = value
                    ToolTip.visible: hovered
                    ToolTip.delay: 600
                    ToolTip.text: qsTr("number of averages")
                }
                DropDown {
                    Layout.preferredWidth: 110
                    visible: dataObjectData.averageType === Measurement.LPF
                    model: ["0.25Hz", "0.5Hz", "1Hz"]
                    currentIndex: dataObjectData.filtersFrequency
                    onActivated: dataObjectData.filtersFrequency = currentIndex
                    ToolTip.visible: hovered
                    ToolTip.delay: 600
                    ToolTip.text: qsTr("low pass filter frequency")
                }
            }

            RowLayout {
                Layout.fillWidth: true
                FieldLabel { text: qsTr("Window") }
                DropDown {
                    Layout.fillWidth: true
                    model: dataObjectData.windows
                    currentIndex: dataObjectData.window
                    onActivated: dataObjectData.window = currentIndex
                }
            }

            PanelButton {
                Layout.fillWidth: true
                text: qsTr("Reset averages")
                shortcutText: Theme.shortcutText("Ctrl+R")
                onClicked: dataObjectData.resetAverage()
            }
        }

        // --- delay ---------------------------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8
            SectionLabel { text: qsTr("Delay") }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                SelectableSpinBox {
                    id: delaySpin
                    Layout.fillWidth: true
                    from: -96000
                    to: 96000
                    editable: true
                    value: dataObjectData.delay
                    onValueModified: dataObjectData.delay = value
                    font.family: Theme.monoFamily
                    textFromValue: function(value, locale) {
                        return Number(value * inspector.msPerSample).toLocaleString(locale, 'f', 2) + " ms";
                    }
                    valueFromText: function(text, locale) {
                        return Math.round(Number.fromLocaleString(locale, text.replace("ms", "").trim()) / inspector.msPerSample);
                    }
                }

                PanelButton {
                    text: qsTr("Apply estimate")
                    onClicked: inspector.applyEstimatedDelay()
                    ToolTip.visible: hovered
                    ToolTip.delay: 600
                    ToolTip.text: qsTr("set delay to the estimated value (%1)").arg(Theme.shortcutText("Ctrl+9"))
                }

                PanelButton {
                    visible: inspector.isLocal
                    text: qsTr("Track")
                    checkable: true
                    checked: dataObjectData.trackDelay
                    onToggled: dataObjectData.trackDelay = checked
                    ToolTip.visible: hovered
                    ToolTip.delay: 600
                    ToolTip.text: qsTr("follow the estimate while it is clear and stable")
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Label {
                    text: qsTr("Estimate")
                    color: Theme.textFaint
                    font.pixelSize: 12
                }
                Label {
                    text: Number(inspector.estimatedMs).toLocaleString(Qt.locale(), 'f', 2) + " ms"
                    color: Theme.textSecondary
                    font.family: Theme.monoFamily
                    font.pixelSize: 12
                }
                Item { Layout.fillWidth: true }
                Label {
                    text: "Δ"
                    color: Theme.textFaint
                    font.pixelSize: 12
                }
                Label {
                    text: Number(inspector.estimatedDeltaMs).toLocaleString(Qt.locale(), 'f', 2) + " ms"
                    color: Math.abs(inspector.estimatedDeltaMs) < 0.1 ? Theme.ok : Theme.warn
                    font.family: Theme.monoFamily
                    font.pixelSize: 12
                }
            }

            PanelButton {
                Layout.fillWidth: true
                checkable: true
                checked: dataObjectData.polarity
                onToggled: dataObjectData.polarity = checked
                text: checked ? qsTr("Polarity inverted") : qsTr("Polarity normal")
                ToolTip.visible: hovered
                ToolTip.delay: 600
                ToolTip.text: qsTr("invert polarity of the measurement channel")
            }
        }

        // --- level ---------------------------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            SectionLabel { text: qsTr("Level") }

            RowLayout {
                Layout.fillWidth: true
                FieldLabel { text: qsTr("Gain") }
                FloatSpinBox {
                    id: gainSpinBox
                    Layout.fillWidth: true
                    value: dataObjectData.gain
                    from: -90
                    to: 90
                    decimals: 1
                    units: "dB"
                    indicators: false
                    onValueModified: dataObjectData.gain = value
                    tooltiptext: qsTr("gain")
                }
            }

            // Sets the gain so the current level reads as the calibrator's level. Common
            // calibrators play 94 dB (1 Pa), 104 dB or 114 dB (10 Pa) SPL at 1 kHz.
            RowLayout {
                Layout.fillWidth: true
                FieldLabel { text: qsTr("Calibrate") }
                Repeater {
                    model: [94, 104, 114]
                    PanelButton {
                        Layout.fillWidth: true
                        text: qsTr("%1 dB").arg(modelData)
                        onClicked: dataObjectData.applyAutoGain(modelData - 140)
                        ToolTip.visible: hovered
                        ToolTip.delay: 600
                        ToolTip.text: qsTr("set the gain so the current level reads %1 dB SPL").arg(modelData)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                FieldLabel { text: qsTr("Ref. offset") }
                FloatSpinBox {
                    Layout.fillWidth: true
                    value: dataObjectData.offset
                    from: -90
                    to: 90
                    decimals: 1
                    units: "dB"
                    indicators: false
                    onValueModified: dataObjectData.offset = value
                    tooltiptext: qsTr("reference offset")
                }
            }
        }

        // --- store ---------------------------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 8

            PanelButton {
                Layout.fillWidth: true
                implicitHeight: 44
                variant: "primary"
                text: qsTr("Store snapshot")
                font.weight: Font.DemiBold
                font.pixelSize: 14
                shortcutText: Theme.shortcutText("Ctrl+C")
                onClicked: inspector.store()
            }
            Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                visible: inspector.isLocal
                text: dataObjectData.calibration ? qsTr("Calibration applied") :
                      dataObjectData.calibrationLoaded ? qsTr("Calibration loaded, not applied") : qsTr("No calibration")
                color: Theme.textFaint
                font.pixelSize: 12
            }
        }
    }

    Shortcut {
        sequence: "Ctrl+C"
        onActivated: inspector.store()
    }

    Shortcut {
        sequence: "Ctrl+9"
        onActivated: inspector.applyEstimatedDelay()
    }

    Component.onCompleted: updateChannels()

    Connections {
        target: dataObjectData
        ignoreUnknownSignals: true
        function onDataChanelChanged() { inspector.syncChannels(); }
        function onReferenceChanelChanged() { inspector.syncChannels(); }
    }

    function updateChannels() {
        var channelNames = Channels.list(deviceModel.channelNames(deviceSelect.currentIndex));
        measurementChannel.model = channelNames;
        referenceChannel.model = channelNames;
        syncChannels();
    }

    // Selects the stored channels. A channel the device doesn't have stays stored
    // (so switching back to its device restores it) and shows as missing.
    function syncChannels() {
        var count = measurementChannel.count;
        measurementChannel.currentIndex = Channels.rowOf(count, dataObjectData.dataChanel);
        referenceChannel.currentIndex = Channels.rowOf(count, dataObjectData.referenceChanel);
    }

    function missingChannelText(channel) {
        // a remote measurement's device isn't in the local list: just name the channel
        if (!isLocal) {
            return Channels.label(null, channel);
        }
        return qsTr("In %1 (not on this device)").arg(channel + 1);
    }

    function applyEstimatedDelay() {
        dataObjectData.delay = dataObjectData.estimated;
    }

    function store() {
        var stored = dataObjectData.store();
        if (stored) {
            stored.data.active = true;
            sourceList.appendItem(stored, true);
        }
    }
}
