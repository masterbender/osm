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
 * Workspace header: project, live state, generator, view presets, command palette.
 * When everything doesn't fit in one row, the view controls (presets and plot count)
 * move to a second row instead of being cut off.
 */
Rectangle {
    id: header

    property string projectTitle: qsTr("Untitled project")
    property string projectSubtitle: ""
    property int liveCount: 0
    property int measurementCount: 0
    property var chartsItem: null           // Charts.qml instance
    property var viewPresets: []            // [{name, types: [...]}]
    property var userViews: []              // views saved with "+", same shape
    signal paletteRequested()
    signal saveViewRequested(string name, var types)
    signal renameViewRequested(int index, string name)
    signal removeViewRequested(int index)
    signal aboutRequested()
    signal menuRequested()
    signal generatorPropertiesRequested()
    signal newSessionRequested()

    readonly property bool remoteGenerator: remoteClient.controlledGenerator && remoteClient.controlledGenerator.data ? true : false
    readonly property var generator: remoteGenerator ? remoteClient.controlledGenerator.data : generatorModel

    readonly property int rowHeight: 52
    readonly property int secondRowHeight: 44
    readonly property int sideMargin: 16
    readonly property int itemSpacing: 8

    /// width one row needs at the items' natural sizes (project block clamped like its layout)
    readonly property real oneRowWidth: 2 * sideMargin
        + Math.min(projectRow.Layout.maximumWidth, Math.max(projectRow.Layout.minimumWidth, projectRow.implicitWidth))
        + liveChip.implicitWidth + generatorButton.implicitWidth + generatorMore.implicitWidth
        + viewsMeasure.implicitWidth + newSessionButton.implicitWidth + searchButton.Layout.minimumWidth
        + (menuButton.visible ? menuButton.implicitWidth + itemSpacing : 0)
        + 8 * itemSpacing     // between the 8 items, spacer included, plus a minimum gap
    readonly property bool twoRows: oneRowWidth > width

    implicitHeight: twoRows ? rowHeight + secondRowHeight : rowHeight
    color: Theme.surface

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.border
    }

    /// a view tab: a preset, or a user view (userIndex >= 0) with a rename/delete menu
    component ViewTab: AbstractButton {
        id: tab
        property string name
        property var types: []
        property int userIndex: -1
        readonly property bool active: header.chartsItem ? header.chartsItem.matchesLayout(types) : false
        implicitHeight: 32
        implicitWidth: Math.min(tabLabel.implicitWidth, 140) + 22
        hoverEnabled: true
        onClicked: header.chartsItem.applyLayout(types)
        TapHandler {
            enabled: tab.userIndex >= 0
            acceptedButtons: Qt.RightButton
            onTapped: header.openViewMenu(tab)
        }
        ToolTip.visible: hovered
        ToolTip.delay: 600
        ToolTip.text: types.join(" · ") + (userIndex >= 0 ? "\n" + qsTr("Right-click to rename or delete") : "")

        background: Rectangle {
            radius: 6
            color: tab.active ? Theme.selected : (tab.hovered ? Theme.hover : "transparent")
        }
        contentItem: Label {
            id: tabLabel
            text: tab.name
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: tab.active ? Theme.text : Theme.textMuted
            font.weight: tab.active ? Font.Medium : Font.Normal
            font.pixelSize: Theme.fontSize
        }
    }

    /// asks for a name and saves the current pane layout as a user view
    function openSaveView(anchor) {
        viewPopup.renameIndex = -1;
        viewPopup.types = header.chartsItem ? header.chartsItem.layoutTypes : [];
        viewPopup.initialName = qsTr("View %1").arg(header.userViews.length + 1);
        viewPopup.openAt(anchor);
    }
    function openRenameView(index, anchor) {
        viewPopup.renameIndex = index;
        viewPopup.types = header.userViews[index].types;
        viewPopup.initialName = header.userViews[index].name;
        viewPopup.openAt(anchor);
    }
    function openViewMenu(tab) {
        viewMenu.viewIndex = tab.userIndex;
        viewMenu.anchor = tab;
        viewMenu.popup();
    }

    Menu {
        id: viewMenu
        property int viewIndex: -1
        property Item anchor: null
        MenuItem {
            text: qsTr("Rename…")
            onTriggered: header.openRenameView(viewMenu.viewIndex, viewMenu.anchor)
        }
        MenuItem {
            text: qsTr("Update to this layout")
            enabled: header.chartsItem && viewMenu.viewIndex >= 0 && viewMenu.viewIndex < header.userViews.length &&
                     !header.chartsItem.matchesLayout(header.userViews[viewMenu.viewIndex].types)
            onTriggered: header.saveViewRequested(header.userViews[viewMenu.viewIndex].name, header.chartsItem.layoutTypes)
        }
        MenuSeparator {}
        MenuItem {
            text: qsTr("Delete")
            onTriggered: header.removeViewRequested(viewMenu.viewIndex)
        }
    }

    Popup {
        id: viewPopup
        property int renameIndex: -1        // -1: save a new view
        property var types: []
        property string initialName: ""
        readonly property bool nameValid: nameField.text.trim().length > 0

        parent: Overlay.overlay
        modal: true
        focus: true
        padding: 16
        width: 300
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        Overlay.modal: Rectangle { color: "transparent" }

        function openAt(anchor) {
            var overlay = Overlay.overlay;
            if (anchor) {
                var p = anchor.mapToItem(overlay, anchor.width / 2, anchor.height + 6);
                x = Math.max(8, Math.min(overlay.width - width - 8, Math.round(p.x - width / 2)));
                y = Math.round(p.y);
            } else {
                x = Math.round((overlay.width - width) / 2);
                y = header.height + 8;
            }
            open();
        }
        function accept() {
            if (!nameValid) {
                return;
            }
            if (renameIndex >= 0) {
                header.renameViewRequested(renameIndex, nameField.text.trim());
            } else {
                header.saveViewRequested(nameField.text.trim(), types);
            }
            close();
        }
        onOpened: {
            nameField.text = initialName;
            nameField.selectAll();
            nameField.forceActiveFocus();
        }

        background: Rectangle {
            radius: Theme.radiusLarge
            color: Theme.raised
            border.color: Theme.borderStrong
        }

        contentItem: ColumnLayout {
            spacing: 10
            Label {
                text: viewPopup.renameIndex >= 0 ? qsTr("Rename view") : qsTr("Save this layout as a view")
                color: Theme.text
                font.pixelSize: Theme.fontSize
                font.weight: Font.DemiBold
            }
            Label {
                Layout.fillWidth: true
                text: viewPopup.types.join(" · ")
                elide: Text.ElideRight
                color: Theme.textMuted
                font.pixelSize: Theme.fontSizeSmall + 1
            }
            PanelTextField {
                id: nameField
                Layout.fillWidth: true
                placeholderText: qsTr("Name")
                onAccepted: viewPopup.accept()
            }
            Label {
                Layout.fillWidth: true
                visible: viewPopup.renameIndex < 0 && header.userViews.some(function (v) { return v.name === nameField.text.trim(); })
                text: qsTr("Replaces the view with this name")
                color: Theme.warn
                font.pixelSize: Theme.fontSizeSmall + 1
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Item { Layout.fillWidth: true }
                PanelButton {
                    text: qsTr("Cancel")
                    variant: "ghost"
                    onClicked: viewPopup.close()
                }
                PanelButton {
                    text: viewPopup.renameIndex >= 0 ? qsTr("Rename") : qsTr("Save")
                    variant: "primary"
                    enabled: viewPopup.nameValid
                    onClicked: viewPopup.accept()
                }
            }
        }
    }

    // view presets + plot count, in the first row or the second
    Component {
        id: viewControls
        RowLayout {
            spacing: header.itemSpacing

            Rectangle {
                implicitHeight: 38
                implicitWidth: tabsRow.implicitWidth + 6
                radius: 9
                color: Theme.raised
                border.color: Theme.border

                Row {
                    id: tabsRow
                    anchors.centerIn: parent
                    spacing: 2

                    Repeater {
                        model: header.viewPresets
                        delegate: ViewTab {
                            name: modelData.name
                            types: modelData.types
                        }
                    }

                    Rectangle {
                        visible: header.userViews.length > 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: 1
                        height: 18
                        color: Theme.border
                    }

                    Repeater {
                        model: header.userViews
                        delegate: ViewTab {
                            name: modelData.name
                            types: modelData.types
                            userIndex: index
                        }
                    }

                    AbstractButton {
                        id: addView
                        implicitHeight: 32
                        implicitWidth: 30
                        hoverEnabled: true
                        onClicked: header.openSaveView(addView)
                        ToolTip.visible: hovered
                        ToolTip.delay: 600
                        ToolTip.text: qsTr("Save this layout as a view")
                        background: Rectangle {
                            radius: 6
                            color: addView.hovered ? Theme.hover : "transparent"
                        }
                        contentItem: Label {
                            text: "+"
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            color: addView.hovered ? Theme.text : Theme.textMuted
                            font.pixelSize: 16
                        }
                    }
                }
            }

            Segmented {
                implicitWidth: 84
                implicitHeight: 32
                model: ["1", "2", "3"]
                currentIndex: header.chartsItem ? header.chartsItem.count - 1 : 0
                onActivated: header.chartsItem.count = index + 1
                ToolTip.visible: hoverHandler.hovered
                ToolTip.delay: 600
                ToolTip.text: qsTr("Number of plots (%1)").arg(Theme.shortcutText("Ctrl+1") + "…" + Theme.shortcutText("Ctrl+3"))
                HoverHandler { id: hoverHandler }
            }
        }
    }

    // never shown: its width decides between one row and two
    Loader {
        id: viewsMeasure
        visible: false
        sourceComponent: viewControls
    }

    RowLayout {
        id: firstRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: header.rowHeight
        anchors.leftMargin: header.sideMargin
        anchors.rightMargin: header.sideMargin
        spacing: header.itemSpacing

        // logo + project
        RowLayout {
            id: projectRow
            spacing: 10
            Layout.minimumWidth: 150
            Layout.maximumWidth: 260

            AbstractButton {
                id: logo
                implicitWidth: 28
                implicitHeight: 28
                hoverEnabled: true
                onClicked: header.aboutRequested()
                ToolTip.visible: hovered
                ToolTip.text: qsTr("About Open Sound Meter")
                ToolTip.delay: 600

                background: Rectangle {
                    radius: 7
                    color: logo.hovered ? Theme.hover : Theme.control
                    border.color: Theme.borderStrong
                }
                contentItem: Canvas {
                    property color stroke: Theme.accent
                    onStrokeChanged: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d");
                        ctx.reset();
                        ctx.strokeStyle = stroke;
                        ctx.lineWidth = 2;
                        ctx.lineCap = "round";
                        ctx.beginPath();
                        ctx.moveTo(5, 17);
                        ctx.bezierCurveTo(8, 17, 8, 9, 11, 9);
                        ctx.bezierCurveTo(14, 9, 14, 20, 17, 20);
                        ctx.bezierCurveTo(20, 20, 20, 12, 23, 12);
                        ctx.stroke();
                    }
                }
            }

            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true
                Label {
                    Layout.fillWidth: true
                    text: header.projectTitle
                    elide: Text.ElideMiddle
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: Theme.text
                }
                Label {
                    id: subtitleLabel
                    Layout.fillWidth: true
                    text: header.projectSubtitle
                    visible: text.length > 0
                    elide: Text.ElideRight
                    font.pixelSize: 12
                    color: Theme.textMuted
                    HoverHandler { id: subtitleHover }
                    ToolTip.visible: subtitleHover.hovered && subtitleLabel.truncated
                    ToolTip.delay: 600
                    ToolTip.text: header.projectSubtitle
                }
            }
        }

        // live state
        Rectangle {
            id: liveChip
            implicitHeight: 36
            implicitWidth: liveRow.implicitWidth + 24
            radius: Theme.radius
            color: Theme.raised
            border.color: Theme.borderStrong

            Row {
                id: liveRow
                anchors.centerIn: parent
                spacing: 8
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8; height: 8; radius: 4
                    color: header.liveCount > 0 ? Theme.ok : Theme.textFaint
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: header.liveCount > 0 ? qsTr("Measuring · %1 live").arg(header.liveCount) :
                          header.measurementCount > 0 ? qsTr("Paused") : qsTr("No measurements")
                    color: Theme.text
                    font.pixelSize: Theme.fontSize
                }
            }
        }

        // generator
        AbstractButton {
            id: generatorButton
            implicitHeight: 36
            implicitWidth: contentItem.implicitWidth + 24
            hoverEnabled: true
            background: Rectangle {
                radius: Theme.radius
                color: generatorButton.down ? Theme.selected : (generatorButton.hovered ? Theme.hover : Theme.raised)
                border.color: Theme.borderStrong
            }
            onClicked: header.generator.enabled = !header.generator.enabled
            ToolTip.visible: hovered
            ToolTip.delay: 600
            ToolTip.text: (header.generator.enabled ? qsTr("Stop generator") : qsTr("Start generator")) +
                          " (" + Theme.shortcutText("Ctrl+G") + ")"

            contentItem: Item {
                implicitWidth: genRow.implicitWidth
                implicitHeight: genRow.implicitHeight
                Row {
                    id: genRow
                    anchors.centerIn: parent
                    spacing: 8

                    Canvas {
                        width: 16; height: 16
                        anchors.verticalCenter: parent.verticalCenter
                        property bool on: header.generator.enabled
                        property color stroke: on ? Theme.warn : Theme.textMuted
                        onStrokeChanged: requestPaint()
                        onOnChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d");
                            ctx.reset();
                            ctx.strokeStyle = stroke;
                            ctx.lineWidth = 1.6;
                            ctx.lineJoin = "round";
                            ctx.beginPath();
                            if (on) {
                                var pts = [[1,8],[3,4],[5,12],[7,2],[9,14],[11,5],[13,10],[15,8]];
                                ctx.moveTo(pts[0][0], pts[0][1]);
                                for (var i = 1; i < pts.length; i++) ctx.lineTo(pts[i][0], pts[i][1]);
                            } else {
                                ctx.moveTo(1, 8); ctx.lineTo(15, 8);
                            }
                            ctx.stroke();
                        }
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: header.generator.enabled ? header.generatorTypeName() : qsTr("Generator off")
                        color: header.generator.enabled ? Theme.warn : Theme.textMuted
                        font.weight: header.generator.enabled ? Font.DemiBold : Font.Normal
                        font.pixelSize: Theme.fontSize
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: header.generator.enabled
                        text: Number(header.generator.gain).toFixed(0).replace("-", "−") + " dBFS" +
                              header.outputsText() +
                              (header.remoteGenerator ? " · @" + header.generator.host : "")
                        color: Theme.textMuted
                        font.family: Theme.monoFamily
                        font.pixelSize: 12
                    }
                }
            }
        }

        PanelButton {
            id: generatorMore
            variant: "ghost"
            implicitHeight: 36
            implicitWidth: 30
            text: "⋯"
            onClicked: header.generatorPropertiesRequested()
            ToolTip.visible: hovered
            ToolTip.delay: 600
            ToolTip.text: qsTr("Generator settings")
        }

        Item { Layout.fillWidth: true }

        Loader {
            active: !header.twoRows
            visible: active
            sourceComponent: viewControls
        }

        PanelButton {
            id: newSessionButton
            implicitHeight: 36
            text: qsTr("New session")
            onClicked: header.newSessionRequested()
            ToolTip.visible: hovered
            ToolTip.delay: 600
            ToolTip.text: qsTr("Set up inputs, test signal and measurements (%1)").arg(Theme.shortcutText("Ctrl+Shift+N"))
        }

        // command palette
        AbstractButton {
            id: searchButton
            implicitHeight: 36
            // shrinks before the header needs a second row
            Layout.fillWidth: true
            Layout.minimumWidth: 150
            Layout.preferredWidth: 210
            Layout.maximumWidth: 210
            hoverEnabled: true
            onClicked: header.paletteRequested()
            ToolTip.visible: hovered && searchButton.width < 200
            ToolTip.delay: 600
            ToolTip.text: qsTr("Search or run a command")

            background: Rectangle {
                radius: Theme.radius
                color: searchButton.hovered ? Theme.hover : Theme.raised
                border.color: Theme.borderStrong
            }
            contentItem: RowLayout {
                spacing: 10
                Canvas {
                    Layout.leftMargin: 2
                    implicitWidth: 15; implicitHeight: 15
                    property color stroke: Theme.textMuted
                    onStrokeChanged: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d");
                        ctx.reset();
                        ctx.strokeStyle = stroke;
                        ctx.lineWidth = 1.6;
                        ctx.lineCap = "round";
                        ctx.beginPath();
                        ctx.arc(6.5, 6.5, 4.7, 0, 2 * Math.PI);
                        ctx.moveTo(10.3, 10.3);
                        ctx.lineTo(14, 14);
                        ctx.stroke();
                    }
                }
                Label {
                    Layout.fillWidth: true
                    text: searchButton.width < 200 ? qsTr("Search…") : qsTr("Search or run…")
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontSize
                    elide: Text.ElideRight
                }
                Kbd {
                    text: Theme.shortcutText("Ctrl+K")
                }
            }
            leftPadding: 12
            rightPadding: 10
        }

        PanelButton {
            id: menuButton
            visible: !applicationAppearance.showMenuBar
            implicitHeight: 36
            implicitWidth: 36
            variant: "ghost"
            text: "☰"
            onClicked: header.menuRequested()
        }
    }

    Loader {
        anchors.left: parent.left
        anchors.top: firstRow.bottom
        anchors.leftMargin: header.sideMargin
        height: header.secondRowHeight - 6
        active: header.twoRows
        visible: active
        sourceComponent: viewControls
    }

    //! " → Out 1–2" for the local generator's output channels (remote generators don't report them)
    function outputsText() {
        var list = header.generator ? header.generator.channelList : undefined;
        if (!list || list.length === 0)
            return "";
        var sorted = list.slice().sort(function (a, b) { return a - b; });
        var parts = [];
        for (var i = 0; i < sorted.length; ) {
            var j = i;
            while (j + 1 < sorted.length && sorted[j + 1] === sorted[j] + 1)
                ++j;
            parts.push(j > i ? (sorted[i] + 1) + "–" + (sorted[j] + 1) : String(sorted[i] + 1));
            i = j + 1;
        }
        return " → " + qsTr("Out %1").arg(parts.join(", "));
    }

    function generatorTypeName() {
        var g = header.generator;
        if (g && g.types && g.type >= 0 && g.type < g.types.length) {
            return g.types[g.type];
        }
        return qsTr("Generator on");
    }
}
