/**
 *  OSM
 *  Copyright (C) 2026  Pavel Smokotnin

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

/**
 * LayoutSelector
 *
 * A bar at the top of the screen for switching between saved chart layouts.
 * Each saved layout remembers the charts count (Single/Double/Three) and the
 * type of graph (Spectrum, Magnitude, Phase, etc.) shown in every chart.
 * Every saved layout is a button in the row; the active one is highlighted.
 */
Item {
    id: layoutSelector
    implicitHeight: toolbar.implicitHeight + 8

    property var ids: []
    property var names: []
    property string currentId: ""
    readonly property int currentLayoutIndex: ids.indexOf(currentId)

    Component.onCompleted: {
        loadList();
        currentId = applicationSettings.value("layouts/currentId", "");
    }

    function loadList() {
        let idsValue = applicationSettings.value("layouts/ids", "");
        let idArr = idsValue.length ? idsValue.split("|") : [];
        let nameArr = [];
        for (let i = 0; i < idArr.length; ++i) {
            nameArr.push(applicationSettings.value("layouts/" + idArr[i] + "/name", ""));
        }
        ids = idArr;
        names = nameArr;
    }

    function persistIds() {
        applicationSettings.setValue("layouts/ids", ids.join("|"));
    }

    function selectLayout(id) {
        currentId = id;
        applicationSettings.setValue("layouts/currentId", currentId);
    }

    function applyLayout(index) {
        if (index < 0 || index >= ids.length) {
            return;
        }
        let id = ids[index];
        let group = "layouts/" + id + "/";
        let count = applicationSettings.value(group + "chartsCount", 1);
        let types = [
            applicationSettings.value(group + "type1", "Spectrum"),
            applicationSettings.value(group + "type2", "Spectrum"),
            applicationSettings.value(group + "type3", "Spectrum"),
        ];
        applicationWindow.charts.applyLayout(types, count);
        selectLayout(id);
    }

    function writeLayoutData(id, name) {
        let group = "layouts/" + id + "/";
        let types = applicationWindow.charts.currentTypes();
        applicationSettings.setValue(group + "name", name);
        applicationSettings.setValue(group + "chartsCount", applicationWindow.charts.count);
        applicationSettings.setValue(group + "type1", types[0]);
        applicationSettings.setValue(group + "type2", types[1]);
        applicationSettings.setValue(group + "type3", types[2]);
    }

    function saveAs(name) {
        let id = "l" + Date.now() + "_" + Math.floor(Math.random() * 1000);
        writeLayoutData(id, name);
        ids = ids.concat([id]);
        names = names.concat([name]);
        persistIds();
        selectLayout(id);
    }

    function updateCurrent() {
        let index = currentLayoutIndex;
        if (index < 0) {
            return;
        }
        writeLayoutData(ids[index], names[index]);
    }

    function deleteCurrent() {
        let index = currentLayoutIndex;
        if (index < 0) {
            return;
        }
        let newIds = ids.slice();
        let newNames = names.slice();
        newIds.splice(index, 1);
        newNames.splice(index, 1);
        ids = newIds;
        names = newNames;
        persistIds();
        selectLayout("");
    }

    Flow {
        id: toolbar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 4
        spacing: 8

        Label {
            text: qsTr("Layouts:")
            verticalAlignment: Text.AlignVCenter
            height: addButton.height
        }

        Repeater {
            model: layoutSelector.names

            Button {
                text: modelData
                highlighted: layoutSelector.ids[index] === layoutSelector.currentId
                onClicked: layoutSelector.applyLayout(index);
            }
        }

        Button {
            id: addButton
            text: "+"
            implicitWidth: 30
            flat: true
            ToolTip.visible: hovered
            ToolTip.text: qsTr("save current screen as a new layout")
            onClicked: {
                saveAsDialog.open();
            }
        }

        Button {
            font.family: "Lucide"
            text: ""
            implicitWidth: 30
            flat: true
            enabled: layoutSelector.currentLayoutIndex >= 0
            ToolTip.visible: hovered
            ToolTip.text: qsTr("update active layout with the current screen")
            onClicked: layoutSelector.updateCurrent();
        }

        Button {
            id: deleteButton
            font.family: "Lucide"
            text: ""
            implicitWidth: 30
            flat: true
            enabled: layoutSelector.currentLayoutIndex >= 0
            ToolTip.visible: hovered
            ToolTip.text: qsTr("delete active layout")
            onClicked: {
                applicationWindow.dialog.title = qsTr("Delete layout \"%1\"?").arg(
                    layoutSelector.names[layoutSelector.currentLayoutIndex]);
                applicationWindow.dialog.accepted.connect(deleteAccepted);
                applicationWindow.dialog.rejected.connect(freeDialog);
                applicationWindow.dialog.open();
            }
            function deleteAccepted() {
                layoutSelector.deleteCurrent();
                freeDialog();
            }
            function freeDialog() {
                applicationWindow.dialog.accepted.disconnect(deleteAccepted);
                applicationWindow.dialog.rejected.disconnect(freeDialog);
            }
        }
    }

    Dialog {
        id: saveAsDialog
        title: qsTr("Save layout as")
        modal: true
        focus: true
        width: 360
        x: (applicationWindow ? (applicationWindow.width  - width) / 2 : 100)
        y: (applicationWindow ? (applicationWindow.height - height) / 2 : 100)
        standardButtons: Dialog.Save | Dialog.Cancel

        TextField {
            id: nameField
            width: parent.width
            placeholderText: qsTr("layout name")
            selectByMouse: true
            onAccepted: saveAsDialog.accept()
        }

        onOpened: {
            nameField.text = "";
            nameField.forceActiveFocus();
        }

        onAccepted: {
            let name = nameField.text.trim();
            if (name.length === 0) {
                return;
            }
            layoutSelector.saveAs(name);
        }
    }
}
