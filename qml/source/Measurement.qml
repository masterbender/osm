/**
 *  OSM
 *  Copyright (C) 2018  Pavel Smokotnin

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
import Audio 1.0
import "qrc:/"
import "qrc:/workspace"
import "qrc:/workspace/Channels.js" as Channels

/**
 * Measurement card in the source list: name, visibility, channels, delay, input levels.
 */
Item {
    id: measurement

    property var dataModel;
    property var dataModelData : dataModel.data
    property bool chartable : true;
    property bool highlight : false;
    property bool hovered : false;
    property string propertiesQml: "qrc:/workspace/MeasurementInspector.qml"
    readonly property bool isCard: true
    readonly property int actionsRightMargin: 40   // keep SourceLayout's hover buttons clear of the eye toggle
    readonly property var modeLabels: ({ "10": "1K", "11": "2K", "12": "4K", "13": "8K",
                                         "14": "16K", "15": "32K", "16": "64K", "LTW": "LTW" })
    height: 136
    width: (parent ? parent.width : 0)

    // channel names of the measurement's input device (null while the device isn't available)
    property var channelNames: null
    readonly property bool channelMissing: !!dataModelData && dataModelData.objectName === "Measurement" &&
                                           (Channels.missing(channelNames, dataModelData.dataChanel) ||
                                            Channels.missing(channelNames, dataModelData.referenceChanel))
    DeviceModel {
        id: inputDevices
        scope: DeviceModel.InputOnly
        onModelReset: measurement.updateChannelNames()
    }
    Connections {
        target: dataModelData
        ignoreUnknownSignals: true
        function onDeviceIdChanged() { measurement.updateChannelNames(); }
    }
    function updateChannelNames() {
        if (!dataModelData || dataModelData.objectName !== "Measurement") {
            channelNames = null;
            return;
        }
        var index = inputDevices.indexOf(dataModelData.deviceId);
        channelNames = index >= 0 ? inputDevices.channelNames(index) : null;
    }

    Rectangle {
        id: card
        anchors.fill: parent
        anchors.bottomMargin: 6
        radius: Theme.radiusLarge
        color: measurement.highlight ? Theme.hover : Theme.raised
        border.width: 1
        border.color: measurement.highlight && dataModelData ? dataModelData.color : Theme.border

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            anchors.leftMargin: 12
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    width: 10; height: 10; radius: 3
                    color: dataModelData ? dataModelData.color : "transparent"
                    opacity: dataModelData && dataModelData.active ? 1 : 0.4
                }

                Label {
                    Layout.fillWidth: true
                    text: dataModelData ? dataModelData.name : ""
                    elide: Text.ElideRight
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: dataModelData && dataModelData.active ? Theme.text : Theme.textMuted
                }

                AbstractButton {
                    id: eye
                    implicitWidth: 28
                    implicitHeight: 28
                    hoverEnabled: true
                    onClicked: if (dataModelData) dataModelData.active = !dataModelData.active
                    ToolTip.visible: hovered
                    ToolTip.delay: 600
                    ToolTip.text: dataModelData && dataModelData.active ? qsTr("Hide from plots") : qsTr("Show on plots")
                    background: Rectangle {
                        radius: 6
                        color: eye.hovered ? Theme.selected : "transparent"
                    }
                    contentItem: Canvas {
                        property bool on: dataModelData ? dataModelData.active : false
                        property color stroke: on ? Theme.textSecondary : Theme.borderDashed
                        onOnChanged: requestPaint()
                        onStrokeChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d");
                            ctx.reset();
                            var ox = (width - 16) / 2, oy = (height - 16) / 2;
                            ctx.translate(ox, oy);
                            ctx.strokeStyle = stroke;
                            ctx.fillStyle = stroke;
                            ctx.lineWidth = 1.4;
                            ctx.beginPath();
                            ctx.moveTo(1, 8);
                            ctx.bezierCurveTo(3, 4, 5.5, 3, 8, 3);
                            ctx.bezierCurveTo(10.5, 3, 13, 4, 15, 8);
                            ctx.bezierCurveTo(13, 12, 10.5, 13, 8, 13);
                            ctx.bezierCurveTo(5.5, 13, 3, 12, 1, 8);
                            ctx.closePath();
                            ctx.stroke();
                            ctx.beginPath();
                            ctx.arc(8, 8, 2.2, 0, 2 * Math.PI);
                            ctx.fill();
                            if (!on) {
                                ctx.beginPath();
                                ctx.moveTo(2, 14);
                                ctx.lineTo(14, 2);
                                ctx.stroke();
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Label {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: !dataModelData ? "" :
                          dataModelData.error ? qsTr("device busy or not supported") :
                          dataModelData.objectName === "Measurement" ?
                              qsTr("%1 ← ref %2").arg(Channels.label(measurement.channelNames, dataModelData.dataChanel))
                                                 .arg(Channels.label(measurement.channelNames, dataModelData.referenceChanel)) :
                              qsTr("remote")
                    color: !dataModelData ? Theme.textMuted :
                           dataModelData.error ? Theme.danger :
                           measurement.channelMissing ? Theme.warn : Theme.textMuted
                    ToolTip.visible: missingHover.hovered && measurement.channelMissing && !dataModelData.error
                    ToolTip.text: qsTr("A channel isn't on this input device. It reads the generator loop until the device is switched back.")
                    HoverHandler { id: missingHover }
                    font.pixelSize: 12
                }
                Label {
                    text: dataModelData ?
                              Number(1000 * dataModelData.delay / Math.max(1, dataModelData.sampleRate)).toLocaleString(Qt.locale(), 'f', 2) + " ms" : ""
                    color: Theme.textMuted
                    font.family: Theme.monoFamily
                    font.pixelSize: 12
                }
            }

            LevelBar {
                Layout.fillWidth: true
                label: "M"
                level: dataModelData ? dataModelData.level : -90
                peak: dataModelData ? dataModelData.measurementPeak : -90
            }

            LevelBar {
                Layout.fillWidth: true
                label: "R"
                level: dataModelData ? dataModelData.referenceLevel : -90
                peak: dataModelData ? dataModelData.referencePeak : -90
            }

            RowLayout {
                spacing: 6

                Label {
                    text: {
                        if (!dataModelData || !dataModelData.modes) {
                            return "";
                        }
                        var mode = dataModelData.modes[dataModelData.mode];
                        var average = [qsTr("no avg"), "LPF", "FIFO " + dataModelData.average][dataModelData.averageType];
                        return (measurement.modeLabels[mode] || mode) + " · " + average +
                                (dataModelData.polarity ? " · ±" : "");
                    }
                    visible: text.length > 0
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontSizeSmall
                    leftPadding: 7; rightPadding: 7; topPadding: 3; bottomPadding: 3
                    background: Rectangle {
                        radius: Theme.radiusSmall
                        color: Theme.hover
                    }
                }

                // average coherence, local measurements only (remote items don't report it)
                Label {
                    id: coherenceChip
                    // NaN (nothing to average) and remote items (undefined) show no chip
                    readonly property real value: dataModelData && isFinite(dataModelData.coherenceAverage) ?
                                                      dataModelData.coherenceAverage : -1
                    visible: value >= 0 && dataModelData.active && !dataModelData.error
                    text: qsTr("coh %1%").arg(Math.round(100 * value))
                    // low coherence often just means no test signal: not shown as an error
                    color: value >= 0.8 ? Theme.ok : value >= 0.5 ? Theme.warn : Theme.textMuted
                    font.family: Theme.monoFamily
                    font.pixelSize: Theme.fontSizeSmall
                    leftPadding: 7; rightPadding: 7; topPadding: 3; bottomPadding: 3
                    background: Rectangle {
                        radius: Theme.radiusSmall
                        color: Theme.hover
                    }
                    ToolTip.visible: coherenceHover.hovered
                    ToolTip.delay: 600
                    ToolTip.text: qsTr("Coherence averaged over 20 Hz – 20 kHz, each octave counting the same. Low values are normal without a test signal.")
                    HoverHandler { id: coherenceHover }
                }
            }
        }
    }

    Component.onCompleted: {
        if (!dataModel || !dataModelData) {
            return;
        }
        updateChannelNames();
        if (!dataModelData.isColorValid()) {
            dataModelData.color = sourceList.nextColor();
        }
        dataModelData.errorChanged.connect(function(error) {
            if (error) {
                applicationWindow.message.showError(qsTr("Can't start the %1.<br/>Device is not supported or busy.").arg(dataModelData.name));
            }
        });
    }
}
