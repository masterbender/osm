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

/// "Label   [control]" row. Give the control Layout.fillWidth: true.
RowLayout {
    property alias label: fieldLabel.text
    property int labelWidth: 92
    Layout.fillWidth: true
    spacing: 8

    Label {
        id: fieldLabel
        Layout.preferredWidth: parent.labelWidth
        visible: text.length > 0
        color: Theme.textMuted
        font.pixelSize: Theme.fontSize
        elide: Text.ElideRight
    }
}