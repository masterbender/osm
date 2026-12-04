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

/// Inspector for the Crest Factor plot (replaces Plot/CrestFactorProperties.qml).
InspectorPage {
    id: page

    PanelTitle {
        title: qsTr("Crest factor plot")
        subtitle: qsTr("Peak to RMS ratio of the visible sources per frequency band.")
    }

    InspectorSection {
        title: qsTr("Scale")

        FieldRow {
            label: qsTr("Resolution")
            TitledCombo {
                Layout.fillWidth: true
                title: qsTr("ppo")
                tooltip: qsTr("points per octave")
                model: [1, 3, 6, 12, 24, 48]
                currentIndex: model.indexOf(page.dataObject.pointsPerOctave)
                onCurrentIndexChanged: page.dataObject.pointsPerOctave = model[currentIndex]
            }
        }
    }

    PlotAxesSection {
        id: axes
        dataObject: page.dataObject
        xDecimals: 0
        xStep: 1
        yStep: 0.1
    }

    PlotOutputSection {
        dataObject: page.dataObject
    }
}
