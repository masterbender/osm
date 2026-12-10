/**
 *  OSM
 *  Copyright (C) 2021  Pavel Smokotnin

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
import QtQml 2.15
import QtQuick 2.15
import QtQuick.Controls 2.15
import Theme 1.0

/**
 * Compact combo box in the workspace style (Theme.controlHeight tall).
 * The popup opens below the control (above it when there is no room)
 * and is at least as wide as the longest entry.
 */
ComboBox {
    id: control

    implicitWidth: 140
    implicitHeight: Theme.controlHeight
    leftPadding: 10
    rightPadding: 26
    topPadding: 0
    bottomPadding: 0
    // Material insets the background by 6 px; the compact controls draw edge to edge
    topInset: 0
    bottomInset: 0
    leftInset: 0
    rightInset: 0
    font.pixelSize: Theme.fontSize
    hoverEnabled: true

    background: Rectangle {
        radius: Theme.radius
        opacity: control.enabled ? 1 : 0.5
        color: control.pressed ? Theme.selected : control.hovered ? Theme.hover : Theme.control
        border.width: 1
        border.color: control.visualFocus || control.popup.visible ? Theme.accent : Theme.borderStrong
    }

    contentItem: Label {
        text: control.displayText
        font: control.font
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
        color: Theme.text
        opacity: control.enabled ? 1 : 0.5
    }

    indicator: Chevron {
        x: control.width - width - 10
        y: (control.height - height) / 2
        opacity: control.enabled ? 1 : 0.5
    }

    delegate: DropDownItem {
        width: ListView.view ? ListView.view.width : implicitWidth
        text: control.textRole ? (Array.isArray(control.model) ? modelData[control.textRole] : model[control.textRole]) : modelData
        current: control.currentIndex === index
        highlighted: control.highlightedIndex === index
    }

    popup: Popup {
        y: control.height + 2
        // keep the popup inside the window; ComboBox flips it above the control when needed
        topMargin: 8
        bottomMargin: 8
        leftMargin: 8
        rightMargin: 8
        padding: 4
        // OutsideParent: a click on the control itself toggles the popup instead of closing and reopening it
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        implicitHeight: Math.min(contentItem.implicitHeight + topPadding + bottomPadding, 420)

        onAboutToShow: width = control.popupWidth()

        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: control.popup.visible ? control.delegateModel : null
            currentIndex: control.highlightedIndex
            highlightMoveDuration: 0
            boundsBehavior: Flickable.StopAtBounds
            ScrollIndicator.vertical: ScrollIndicator {}
        }

        background: Rectangle {
            color: Theme.raised
            radius: Theme.radius
            border.width: 1
            border.color: Theme.borderStrong
        }

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 80 }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 60 }
        }
    }

    /// popup width: the control's width, or wider when an entry needs it
    function popupWidth() {
        let widest = 0;
        for (let i = 0; i < control.count; ++i) {
            metrics.text = control.textAt(i);
            widest = Math.max(widest, metrics.advanceWidth);
        }
        // item padding (20) + popup padding (8) + room for check marks in multi-select lists (32)
        return Math.max(control.width, Math.ceil(widest) + 60);
    }

    TextMetrics {
        id: metrics
        font: control.font
    }
}
