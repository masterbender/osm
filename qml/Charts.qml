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
import QtQuick 2.7
import QtQuick.Controls 1.4 //SplitView needs exactly 1.4
import QtQuick.Layouts 1.3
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
        first.height = second.height = third.height = (chartsLayout.height - gap * (count - 1)) / count;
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
        readonly property int minimunHeight: 100

         Chart {
             id: first
             Layout.fillWidth: true
             Layout.minimumHeight: sv.minimunHeight
             Layout.preferredWidth: parent.width
             Layout.fillHeight: true
             height: applicationSettings.value("layout/charts/1/height")
             onHeightChanged: applicationSettings.setValue("layout/charts/1/height", height)
             type: applicationSettings.value("layout/charts/1/type", "Spectrum")
             onTypeChanged: applicationSettings.setValue("layout/charts/1/type", type)

             Component.onCompleted: {
                 settings = applicationSettings.getGroup("layout/charts/1");
             }
         }

         Chart {
             id: second
             visible: chartsLayout.count > 1
             Layout.fillWidth: true
             Layout.minimumHeight: sv.minimunHeight
             Layout.preferredWidth: parent.width
             height: applicationSettings.value("layout/charts/2/height")
             onHeightChanged: applicationSettings.setValue("layout/charts/2/height", height)
             type: applicationSettings.value("layout/charts/2/type", "Spectrum")
             onTypeChanged: applicationSettings.setValue("layout/charts/2/type", type)

             Component.onCompleted: {
                 settings = applicationSettings.getGroup("layout/charts/2");
             }
         }

         Chart {
             id: third
             visible: chartsLayout.count > 2
             Layout.fillWidth: true
             Layout.minimumHeight: sv.minimunHeight
             Layout.preferredWidth: parent.width
             height: applicationSettings.value("layout/charts/3/height")
             onHeightChanged: applicationSettings.setValue("layout/charts/3/height", height)
             type: applicationSettings.value("layout/charts/3/type", "Spectrum")
             onTypeChanged: applicationSettings.setValue("layout/charts/3/type", type)

             Component.onCompleted: {
                 settings = applicationSettings.getGroup("layout/charts/3");
             }
         }

         // the gap between plot cards is the resize handle; a pill shows while it is hovered.
         // Double click shares the height equally.
         handleDelegate: Item {
             height: chartsLayout.gap

             Rectangle {
                 anchors.centerIn: parent
                 width: 40
                 height: 4
                 radius: 2
                 color: styleData.pressed ? Theme.accent : Theme.borderStrong
                 visible: styleData.hovered || styleData.pressed
             }

             // SplitView puts its own drag MouseArea over the delegate (a sibling in the
             // handle's Loader), so a MouseArea in here never sees the double click
             Component.onCompleted: {
                 var siblings = parent ? parent.children : [];
                 for (var i = 0; i < siblings.length; i++) {
                     if (siblings[i] !== this && siblings[i].doubleClicked !== undefined) {
                         siblings[i].doubleClicked.connect(chartsLayout.autoHeight);
                     }
                 }
             }
         }
     }

}
