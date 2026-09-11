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
pragma Singleton
import QtQuick 2.7

QtObject {
    readonly property bool dark: applicationAppearance.darkMode

    //light theme window chrome (dark theme uses Material.backgroundColor directly)
    readonly property color windowBackground: "#FFFFFF"
    readonly property color contentBackground: "#ECECEC"

    //chart cursor label shadow
    readonly property color cursorShadow: dark ? "#40000000" : "#99FFFFFF"

    //hover tint for drag handles/splitters
    readonly property color dragHandleHover: dark ? "#40FFFFFF" : "#40000000"
}
