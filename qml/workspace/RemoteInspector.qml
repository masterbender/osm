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

/// Inspector for remote control (replaces RemoteProperties.qml).
InspectorPage {
    id: page

    PanelTitle {
        title: qsTr("Remote control")
        subtitle: qsTr("Share measurements with other Open Sound Meter instances.")
    }

    // --- server ------------------------------------------------------------
    InspectorSection {
        title: qsTr("Server")

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            PanelButton {
                Layout.fillWidth: true
                checkable: true
                text: qsTr("Server")
                checked: remoteServer.active
                onCheckedChanged: {
                    remoteServer.active = checked;
                }
            }

            PanelButton {
                Layout.fillWidth: true
                checkable: true
                text: qsTr("Generator")
                checked: remoteServer.generatorEnable
                onCheckedChanged: {
                    remoteServer.generatorEnable = checked;
                }
                ToolTip.visible: hovered
                ToolTip.text: qsTr("enable for remote")
            }
        }

        Label {
            Layout.fillWidth: true
            visible: text.length > 0
            text: remoteServer.lastConnected ? "Last connected client: <b>" + remoteServer.lastConnected + "</b>" : ""
            wrapMode: Text.WordWrap
            textFormat: Text.RichText
            color: Theme.textSecondary
            font.pixelSize: 12
        }
    }

    // --- client ------------------------------------------------------------
    InspectorSection {
        title: qsTr("Client")

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            PanelButton {
                Layout.fillWidth: true
                checkable: true
                text: qsTr("Client")
                checked: remoteClient.active
                onCheckedChanged: {
                    remoteClient.active = checked;
                }
            }

            PanelButton {
                font.family: "Osm"
                font.bold: false
                text: ""
                onClicked: remoteClient.reset()
                ToolTip.visible: hovered
                ToolTip.text: qsTr("remove remote sources and reconnect")
            }
        }
    }

    // --- about -------------------------------------------------------------
    InspectorSection {
        PanelButton {
            Layout.fillWidth: true
            variant: "ghost"
            text: qsTr("About remote control")
            onClicked: {
                Qt.openUrlExternally("https://opensoundmeter.com/api");
            }
        }
    }
}
