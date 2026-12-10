/**
 *  OSM
 *  Copyright (C) 2022  Pavel Smokotnin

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
import Theme 1.0
import "qrc:/workspace"

/// Source shared by another Open Sound Meter: connection state, host and a refresh button.
SourceRow {
    id: item
    propertiesQml: "qrc:/workspace/RemoteItemInspector.qml"
    detail: dataModelData ? "@" + dataModelData.host : ""

    Rectangle {
        width: 7
        height: 7
        radius: 3.5
        // 1: waiting for data, 2: up to date, anything else: error or unknown
        color: !item.dataModelData ? Theme.danger :
               item.dataModelData.state === 2 ? Theme.ok :
               item.dataModelData.state === 1 ? Theme.warn : Theme.danger
    }

    AbstractButton {
        id: refresh
        implicitWidth: 22
        implicitHeight: 22
        hoverEnabled: true
        onClicked: if (item.dataModelData) item.dataModelData.refresh()
        ToolTip.visible: hovered
        ToolTip.delay: 600
        ToolTip.text: qsTr("Refresh data")
        background: Rectangle {
            radius: Theme.radiusSmall
            color: refresh.hovered ? Theme.selected : "transparent"
        }
        contentItem: Label {
            text: "\ue808"
            font.family: "Osm"
            font.pixelSize: 11
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: Theme.textMuted
        }
    }

    Component.onCompleted: {
        if (!dataModelData) {
            return;
        }
        if (dataModelData.objectName === "RemoteMeasurement") {
            propertiesQml = "qrc:/workspace/MeasurementInspector.qml";
        } else if (dataModelData.objectName === "RemoteStored") {
            propertiesQml = "qrc:/workspace/StoredInspector.qml";
        }
    }
}
