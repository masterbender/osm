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
import "qrc:/elements"

/**
 * "Sources" filter and "Save as image…" for a plot (dataObject = chart plot).
 */
InspectorSection {
    id: output
    property var dataObject
    property bool showSourceFilter: true
    title: qsTr("Display")

    FieldRow {
        visible: output.showSourceFilter
        label: qsTr("Sources")
        Select {
            Layout.fillWidth: true
            tooltip: qsTr("show only selected sources")
            sources: sourceList
            dataObject: output.dataObject
        }
    }

    PanelButton {
        Layout.fillWidth: true
        text: qsTr("Save plot as image…")
        onClicked: imageDialog.open()
    }

    FileDialog {
        id: imageDialog
        fileMode: FileDialog.SaveFile
        title: qsTr("Please choose a file's name")
        currentFolder: StandardPaths.writableLocation(StandardPaths.HomeLocation)
        defaultSuffix: "png"
        onAccepted: {
            var plot = output.dataObject;
            plot.parent.grabToImage(function(result) {
                result.saveToFile(plot.parent.urlForGrab(imageDialog.selectedFile));
            });
        }
    }
}