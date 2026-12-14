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
 * Inspector for a generic remote item (replaces source/RemoteItemProperties.qml).
 * Name and color belong to the remote host and are shown read only.
 */
InspectorPage {
    id: page

    SourceTitle {
        target: page.dataObject
        badge: qsTr("REMOTE")
        editable: false
        enabled: false          // no color editing for remote items (as before)
    }

    InspectorSection {
        title: qsTr("Remote")

        FieldRow {
            label: qsTr("Name")
            Label {
                Layout.fillWidth: true
                text: page.dataObject.data ? page.dataObject.data.name : ""
                elide: Text.ElideRight
                color: Theme.text
                font.pixelSize: Theme.fontSize
            }
        }

        FieldRow {
            label: qsTr("Host")
            Label {
                Layout.fillWidth: true
                text: page.dataObject.data ? page.dataObject.data.host : ""
                elide: Text.ElideRight
                color: Theme.text
                font.family: Theme.monoFamily
                font.pixelSize: Theme.fontSize
            }
        }

        PanelButton {
            Layout.fillWidth: true
            text: qsTr("Refresh")
            onClicked: page.dataObject.data.refresh();
        }
    }
}
