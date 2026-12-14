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

/// Inspector heading for non-source panels (plots, generator, tools).
ColumnLayout {
    property alias title: titleLabel.text
    property alias subtitle: subtitleLabel.text
    Layout.fillWidth: true
    Layout.rightMargin: 30      // room for the inspector's close button
    spacing: 2

    Label {
        id: titleLabel
        Layout.fillWidth: true
        elide: Text.ElideRight
        color: Theme.text
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.DemiBold
    }
    Label {
        id: subtitleLabel
        Layout.fillWidth: true
        visible: text.length > 0
        wrapMode: Text.WordWrap
        color: Theme.textMuted
        font.pixelSize: 12
    }
}