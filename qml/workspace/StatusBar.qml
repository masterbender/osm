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
import Audio 1.0
import Theme 1.0

/**
 * Footer: audio device and format of the focused measurement, source count, remote state.
 */
Rectangle {
    id: statusBar
    property var measurement: null      // Measurement (data object) shown in the bar
    property int sourceCount: 0
    signal remoteRequested()

    implicitHeight: 28
    color: Theme.surface

    Rectangle {
        anchors.top: parent.top
        width: parent.width
        height: 1
        color: Theme.border
    }

    // DeviceModel has no name lookup by id: use an invisible combo box to resolve it
    ComboBox {
        id: deviceResolver
        visible: false
        model: DeviceModel { id: deviceModel; scope: DeviceModel.InputOnly }
        textRole: "name"
        currentIndex: statusBar.measurement && statusBar.measurement.deviceId !== undefined ?
                          deviceModel.indexOf(statusBar.measurement.deviceId) : -1
    }

    component StatusText: Label {
        font.family: Theme.monoFamily
        font.pixelSize: 12
        color: Theme.textFaint
        Layout.alignment: Qt.AlignVCenter
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 18

        StatusText {
            text: statusBar.measurement ?
                      (deviceResolver.currentIndex >= 0 ? deviceResolver.currentText : qsTr("no input device")) :
                      qsTr("no measurement")
            color: statusBar.measurement && statusBar.measurement.error ? Theme.danger : Theme.textFaint
        }
        StatusText {
            visible: statusBar.measurement ? true : false
            text: statusBar.measurement ? Number(statusBar.measurement.sampleRate / 1000).toLocaleString(Qt.locale(), 'f', 1) + " kHz" : ""
        }
        StatusText {
            visible: statusBar.measurement && statusBar.measurement.error ? true : false
            text: qsTr("device busy or not supported")
            color: Theme.danger
        }
        StatusText {
            text: qsTr("%n source(s)", "", statusBar.sourceCount)
        }

        Item { Layout.fillWidth: true }

        StatusText {
            id: remoteLabel
            text: remoteServer.active ? qsTr("Remote · on") : qsTr("Remote · off")
            color: remoteServer.active ? Theme.ok : Theme.textFaint
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: statusBar.remoteRequested()
            }
        }
        StatusText {
            text: appVersion
        }
    }
}
