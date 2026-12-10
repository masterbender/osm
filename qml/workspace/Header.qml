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
    signal paletteRequested()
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
                        delegate: AbstractButton {
                            id: tab
                            readonly property bool active: header.chartsItem ? header.chartsItem.matchesLayout(modelData.types) : false
                            implicitHeight: 32
                            implicitWidth: tabLabel.implicitWidth + 22
                            hoverEnabled: true
                            onClicked: header.chartsItem.applyLayout(modelData.types)
                            ToolTip.visible: hovered
                            ToolTip.delay: 600
                            ToolTip.text: modelData.types.join(" · ")

                            background: Rectangle {
                                radius: 6
                                color: tab.active ? Theme.selected : (tab.hovered ? Theme.hover : "transparent")
                            }
                            contentItem: Label {
                                id: tabLabel
                                text: modelData.name
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                color: tab.active ? Theme.text : Theme.textMuted
                                font.weight: tab.active ? Font.Medium : Font.Normal
                                font.pixelSize: Theme.fontSize
                            }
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
