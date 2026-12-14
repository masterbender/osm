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

/**
 * Inspector heading for a source: color swatch (click: pick, right click: next color),
 * editable name and a small badge (e.g. "STORED", "MATH").
 */
RowLayout {
    id: title
    property var target                 // Shared::Source
    property string badge: ""
    property color badgeColor: Theme.textMuted
    property bool editable: true
    signal nameEdited()
    Layout.fillWidth: true
    Layout.rightMargin: 30              // room for the inspector's close button
    spacing: 10

    ColorPicker {
        Layout.preferredWidth: 16
        Layout.preferredHeight: 16
        color: title.target && title.target.data ? title.target.data.color : "transparent"
        onColorChanged: if (title.target && title.target.data) title.target.data.color = color
        ToolTip.visible: swatchHover.hovered
        ToolTip.delay: 600
        ToolTip.text: qsTr("series color · right click for next color")
        HoverHandler { id: swatchHover }
    }

    NameField {
        Layout.fillWidth: true
        visible: title.editable
        target: title.target
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.DemiBold
        background: null
        leftPadding: 0
        onTextEdited: title.nameEdited()
    }

    Label {
        Layout.fillWidth: true
        visible: !title.editable
        text: title.target && title.target.data ? title.target.data.name : ""
        elide: Text.ElideRight
        color: Theme.text
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.DemiBold
    }

    Label {
        visible: title.badge.length > 0
        text: title.badge
        color: title.badgeColor
        font.pixelSize: Theme.fontSizeSmall
        leftPadding: 7; rightPadding: 7; topPadding: 3; bottomPadding: 3
        background: Rectangle {
            radius: Theme.radiusSmall
            color: "transparent"
            border.color: Theme.borderStrong
        }
    }
}