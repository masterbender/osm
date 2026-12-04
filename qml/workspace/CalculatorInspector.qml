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

/**
 * Wavelength calculator (replaces Calculator.qml).
 * dataObject is null (menu) or {frequency} / {time} from a chart click.
 */
InspectorPage {
    id: page
    property var temp : 20
    property double speed : speedOfSound()
    property var frequency: 1000
    property double wave
    property var mode: 0 //0 - meter | 1 - foot

    function speedOfSound() {
        return 20.05 * Math.sqrt(273.15 + temp);
    }

    function waveLength() {
        return wave = (mode ? 3.281 : 1) * speed / frequency;
    }

    onTempChanged:     speed = speedOfSound();
    onWaveChanged: frequency = (mode ? 3.281 : 1) * speed / wave;
    onFrequencyChanged: waveLength();
    onSpeedChanged:     waveLength();
    onModeChanged:      waveLength();

    PanelTitle {
        title: qsTr("Wavelength calculator")
        subtitle: qsTr("Frequency, period and wavelength in air.")
    }

    // --- frequency ---------------------------------------------------------
    InspectorSection {
        title: qsTr("Frequency")

        FieldRow {
            label: qsTr("Frequency")
            SelectableSpinBox {
                id: frequencySB
                Layout.fillWidth: true
                editable: true
                from: 1
                to: 200000
                value: page.frequency
                onValueModified: page.frequency = value;
                ToolTip.visible: hovered
                ToolTip.text: qsTr("frequency")

                textFromValue: function(value, locale) {
                    return Number(value) + " Hz"
                }

                valueFromText: function(text, locale) {
                    return parseInt(text)
                }
            }
        }

        FieldRow {
            label: qsTr("Period")
            SelectableSpinBox {
                id: time
                property int decimals: 1000
                Layout.fillWidth: true
                editable: true
                stepSize: 10
                from:  1000 * decimals / frequencySB.to
                to:    1000 * decimals / frequencySB.from
                value: 1000 * decimals / page.frequency
                onValueModified: {
                    page.frequency = Math.round(10000 * decimals / value) / 10;
                }
                ToolTip.visible: hovered
                ToolTip.text: qsTr("period")

                textFromValue: function(value, locale) {
                    return Number(value / decimals).toLocaleString(locale, 'f', 3) + " ms";
                }

                valueFromText: function(text, locale) {
                    return parseFloat(text.replace(',', '.')) * decimals
                }
            }
        }
    }

    // --- air ---------------------------------------------------------------
    InspectorSection {
        title: qsTr("Air")

        FieldRow {
            label: qsTr("Temperature")
            SelectableSpinBox {
                Layout.fillWidth: true
                value: page.temp
                onValueChanged: {
                    if (value != page.temp) {
                        page.temp = value;
                    }
                }
                from: -30
                to: 50
                editable: true

                ToolTip.visible: hovered
                ToolTip.text: Number(value * 9/5 + 32).toLocaleString(locale, 'f', 0) + "ºF"

                textFromValue: function(value, locale) {
                    return Number(value) + "ºC"
                }

                valueFromText: function(text, locale) {
                    return parseInt(text)
                }
            }
        }

        FieldRow {
            label: qsTr("Speed")
            SelectableSpinBox {
                id: airSpeed
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                value: page.speed * 10
                from: 0
                to: 5000
                editable: false
                down.indicator.visible: false
                up.indicator.visible:   false
                down.indicator.enabled: false
                up.indicator.enabled:   false

                textFromValue: function(value, locale) {
                    return Number(page.speed).toLocaleString(locale, 'f', 1) + " m/s";
                }

                ToolTip.visible: hovered
                ToolTip.text: qsTr("speed of sound");
            }
        }
    }

    // --- wavelength --------------------------------------------------------
    InspectorSection {
        title: qsTr("Wavelength")

        FieldRow {
            label: qsTr("Units")
            Segmented {
                Layout.fillWidth: true
                model: [qsTr("meter"), qsTr("foot")]
                currentIndex: page.mode
                onActivated: {
                    if (page.mode != index) {
                        page.mode = index
                    }
                }
            }
        }

        FieldRow {
            label: qsTr("λ")
            SelectableSpinBox {
                id: wavelength
                property int decimals: 1000
                Layout.fillWidth: true
                editable: true
                stepSize: 10
                from:  1
                to:    100000 * decimals
                value: page.wave * decimals
                onValueModified: page.wave = value / decimals

                ToolTip.visible: hovered
                ToolTip.text: qsTr("wave length")

                textFromValue: function(value, locale) {
                    return Number(value / decimals).toLocaleString(locale, 'f', 3) + (page.mode ? " ft" : " m");
                }

                valueFromText: function(text, locale) {
                    return parseFloat(text.replace(',', '.')) * decimals;
                }
            }
        }

        FieldRow {
            label: qsTr("λ / 2")
            SelectableSpinBox {
                property int decimals: 1000
                Layout.fillWidth: true
                editable: true
                stepSize: 1
                from:  1
                to:    100000 * decimals
                value: page.wave * decimals / 2
                onValueModified: page.wave = value * 2 / decimals

                ToolTip.visible: hovered
                ToolTip.text: qsTr("wave length / 2")

                textFromValue: function(value, locale) {
                    return Number(value / decimals).toLocaleString(locale, 'f', 3) + (page.mode ? " ft" : " m");
                }

                valueFromText: function(text, locale) {
                    return parseFloat(text.replace(',', '.')) * decimals;
                }
            }
        }
    }

    Component.onCompleted: {
        if (page.dataObject && page.dataObject.frequency) {
            page.frequency = page.dataObject.frequency;
        } else if (page.dataObject && page.dataObject.time) {
            page.frequency = 1000 / page.dataObject.time;
        }
    }
}
