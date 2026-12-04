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

/**
 * Right-hand inspector column. Hosts a vertical properties panel for the selected item.
 * Opened through applicationWindow.properiesbar.open(), which routes panels that have
 * an inspector version here (see PropetiesBar.inspectorPanels).
 */
Rectangle {
    id: inspector
    property var currentObject: null
    property string currentQml: ""
    readonly property bool hasContent: currentQml.length > 0
    signal closeRequested()

    color: Theme.surface

    Rectangle {
        anchors.left: parent.left
        width: 1
        height: parent.height
        color: Theme.border
    }

    Loader {
        id: loader
        anchors.fill: parent
        anchors.leftMargin: 1
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width - 48
        visible: !inspector.hasContent
        spacing: 8

        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: qsTr("Select a measurement to edit its input, analysis and delay.")
            color: Theme.textMuted
            font.pixelSize: Theme.fontSize
        }
        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: qsTr("Press %1 to search commands.").arg(Theme.shortcutText("Ctrl+K"))
            color: Theme.textFaint
            font.pixelSize: 12
        }
    }

    PanelButton {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 10
        z: 2
        visible: inspector.hasContent
        variant: "ghost"
        implicitWidth: 28
        implicitHeight: 28
        text: "✕"
        onClicked: inspector.closeRequested()
        ToolTip.visible: hovered
        ToolTip.delay: 600
        ToolTip.text: qsTr("Close inspector")
    }

    function show(object, qml) {
        currentObject = object;
        currentQml = qml;
        loader.setSource(qml, { dataObject: object });
    }

    function clear() {
        loader.source = "";
        currentObject = null;
        currentQml = "";
    }
}
