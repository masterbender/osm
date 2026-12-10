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

/// Inspector for the Impulse plot (replaces Plot/ImplulseProperties.qml).
InspectorPage {
    id: page

    PanelTitle {
        title: qsTr("Impulse plot")
        subtitle: qsTr("Impulse response of the visible sources.")
    }

    InspectorSection {
        title: qsTr("Scale")

        FieldRow {
            label: qsTr("Y axis")
            Segmented {
                Layout.fillWidth: true
                model: [qsTr("Linear"), qsTr("Log")]
                currentIndex: page.dataObject.mode
                onActivated: page.dataObject.mode = index
            }
        }
        PanelCheckBox {
            text: qsTr("Normalize")
            checked: page.dataObject.normalized
            onToggled: page.dataObject.normalized = checked

            ToolTip.visible: hovered
            ToolTip.text: qsTr("normalize data")
        }
    }

    PlotAxesSection {
        id: axes
        dataObject: page.dataObject
        yStep: 0.1
    }

    PlotOutputSection {
        dataObject: page.dataObject
    }
}
