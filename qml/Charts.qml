/**
 *  OSM
 *  Copyright (C) 2018  Pavel Smokotnin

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
import QtQuick
import QtQuick.Controls
import Theme 1.0

Item {
    id: chartsLayout
    property int count: applicationSettings.value("layout/charts/count", 1)

    Component.onCompleted: {
        chartsLayout.onCountChanged.connect(updateCount);
    }

    /// gap between plot cards; it is also the resize handle
    readonly property int gap: 12

    function autoHeight() {
        // the top pane fills what is left, so setting the others is enough
        second.SplitView.preferredHeight = third.SplitView.preferredHeight
                = (chartsLayout.height - gap * (count - 1)) / count;
    }

    /// saved height of pane `n` (1..3), or -1 when there is none
    function savedHeight(n) {
        var h = Number(applicationSettings.value("layout/charts/" + n + "/height"));
        return h > 0 ? h : -1;
    }
    function storeHeight(n, pane) {
        // hidden panes are 0 high: keep the last real height
        if (pane.visible && pane.height > 0) {
            applicationSettings.setValue("layout/charts/" + n + "/height", pane.height);
        }
    }

    /// plot object of pane `index` (0 = top), e.g. to open its settings
    function plotAt(index) {
        var panes = [first, second, third];
        return index >= 0 && index < panes.length ? panes[index].plot : null;
    }

    /// types of the visible plots, top to bottom
    readonly property var layoutTypes: [first.type, second.type, third.type].slice(0, count)

    function matchesLayout(types) {
        if (types.length !== count) {
            return false;
        }
        for (var i = 0; i < types.length; i++) {
            if (layoutTypes[i] !== types[i]) {
                return false;
            }
        }
        return true;
    }

    /// show `types` (1..3 plot type names) top to bottom
    function applyLayout(types) {
        var panes = [first, second, third];
        // changeType() moves an open plot inspector over to the new plot
        for (var i = 0; i < types.length && i < panes.length; i++) {
            panes[i].changeType(types[i]);
        }
        count = Math.min(types.length, panes.length);
        autoHeight();
    }

    /// make sure a plot of `type` is visible: reuse, add a pane, or replace the bottom one
    function showType(type) {
        var panes = [first, second, third];
        for (var i = 0; i < count; i++) {
            if (panes[i].type === type) {
                return;
            }
        }
        if (count < panes.length) {
            panes[count].changeType(type);
            count = count + 1;
        } else {
            panes[panes.length - 1].changeType(type);
        }
        autoHeight();
    }

    function updateCount() {
        autoHeight();
        applicationSettings.setValue("layout/charts/count", count)
    }

    SplitView {
        id: sv
        anchors.fill: parent
        orientation: Qt.Vertical
        hoverEnabled: true
        readonly property int minimunHeight: 100

        Chart {
            id: first
            SplitView.minimumHeight: sv.minimunHeight
            SplitView.fillHeight: true
            onHeightChanged: chartsLayout.storeHeight(1, first)
            type: applicationSettings.value("layout/charts/1/type", "Spectrum")
            onTypeChanged: applicationSettings.setValue("layout/charts/1/type", type)

            Component.onCompleted: {
                settings = applicationSettings.getGroup("layout/charts/1");
            }
        }

        Chart {
            id: second
            visible: chartsLayout.count > 1
            SplitView.minimumHeight: sv.minimunHeight
            SplitView.preferredHeight: chartsLayout.savedHeight(2)
            onHeightChanged: chartsLayout.storeHeight(2, second)
            type: applicationSettings.value("layout/charts/2/type", "Spectrum")
            onTypeChanged: applicationSettings.setValue("layout/charts/2/type", type)

            Component.onCompleted: {
                settings = applicationSettings.getGroup("layout/charts/2");
            }
        }

        Chart {
            id: third
            visible: chartsLayout.count > 2
            SplitView.minimumHeight: sv.minimunHeight
            SplitView.preferredHeight: chartsLayout.savedHeight(3)
            onHeightChanged: chartsLayout.storeHeight(3, third)
            type: applicationSettings.value("layout/charts/3/type", "Spectrum")
            onTypeChanged: applicationSettings.setValue("layout/charts/3/type", type)

            Component.onCompleted: {
                settings = applicationSettings.getGroup("layout/charts/3");
            }
        }

        // the gap between plot cards is the resize handle; a pill shows while it is hovered.
        // Double click shares the height equally.
        handle: Item {
            id: splitHandle
            implicitHeight: chartsLayout.gap

            Rectangle {
                anchors.centerIn: parent
                width: 40
                height: 4
                radius: 2
                color: splitHandle.SplitHandle.pressed ? Theme.accent : Theme.borderStrong
                visible: splitHandle.SplitHandle.hovered || splitHandle.SplitHandle.pressed
            }

            // SplitView grabs the press on a handle for dragging, so a TapHandler or MouseArea
            // here never sees a double click; detect it from SplitHandle.pressed instead
            property double lastRelease: 0
            property bool secondClick: false
            readonly property bool handlePressed: SplitHandle.pressed
            onHandlePressedChanged: {
                var now = Date.now();
                if (handlePressed) {
                    secondClick = now - lastRelease < Qt.styleHints.mouseDoubleClickInterval;
                } else {
                    lastRelease = secondClick ? 0 : now;
                    if (secondClick) {
                        secondClick = false;
                        Qt.callLater(chartsLayout.autoHeight);
                    }
                }
            }
        }
    }

}
