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

/// Inspector for the RTA plot (replaces Plot/RTAProperties.qml).
InspectorPage {
    id: page

    PanelTitle {
        title: qsTr("RTA plot")
        subtitle: qsTr("Real-time spectrum of the visible sources.")
    }

    InspectorSection {
        title: qsTr("Scale")

        FieldRow {
            label: qsTr("Values in")
            Segmented {
                Layout.fillWidth: true
                model: ["dBfs", "SPL", qsTr("phons")]
                currentIndex: page.dataObject.scale
                onActivated: page.dataObject.scale = index
            }
        }
    }

    InspectorSection {
        title: qsTr("Rendering")

        FieldRow {
            label: qsTr("Render as")
            Segmented {
                id: mode
                // 0 - line, 1 - bars, 2 - lines (Chart::RTAPlot::Mode)
                property bool checkModePPO: false
                Layout.fillWidth: true
                model: [qsTr("Line"), qsTr("Bars"), qsTr("Lines")]
                currentIndex: page.dataObject.mode
                onActivated: page.dataObject.mode = index
                onCurrentIndexChanged: {
                    page.dataObject.mode = currentIndex;
                    if (checkModePPO) {
                        if (currentIndex === 1 /*bars*/ && page.dataObject.pointsPerOctave === 0) {
                            page.dataObject.pointsPerOctave = 12;
                        } else if (currentIndex === 0 /*line*/) {
                            page.dataObject.pointsPerOctave = 0;
                        }
                    }
                }
            }
        }
        FieldRow {
            visible: mode.currentIndex !== 2 /*lines*/
            label: qsTr("Resolution")
            TitledCombo {
                Layout.fillWidth: true
                title: qsTr("ppo")
                tooltip: qsTr("points per octave")
                model: [1, 3, 6, 12, 24, 48, "off"]
                currentIndex: {
                    model.indexOf(page.dataObject.pointsPerOctave ? page.dataObject.pointsPerOctave : "off")
                }
                onCurrentIndexChanged: {
                    page.dataObject.pointsPerOctave = model[currentIndex] === "off" ? 0 : model[currentIndex];
                    if (model[currentIndex] === "off" && page.dataObject.mode === 1 /*bars*/) {
                        page.dataObject.mode = 0;
                    }
                }
            }
        }
        CheckBox {
            text: qsTr("Hold peaks")
            visible: mode.currentIndex !== 0 /*line*/
            checked: page.dataObject.showPeaks
            onToggled: page.dataObject.showPeaks = checked
            ToolTip.visible: hovered
            ToolTip.text: qsTr("show peaks")
        }
    }

    // whole Hz and dB; the y unit follows the scale (dB, or ph for phons)
    PlotAxesSection {
        id: axes
        dataObject: page.dataObject
        xDecimals: 0
        xStep: 1
        yDecimals: 0
        yStep: 1

        Connections {
            target: page.dataObject
            function onScaleChanged() { axes.refreshY(); }
        }
    }

    PlotOutputSection {
        dataObject: page.dataObject
    }

    Component.onCompleted: {
        mode.checkModePPO = true;
    }
}
