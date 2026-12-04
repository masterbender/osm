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
pragma Singleton
import QtQuick 2.15

/**
 * Design tokens for the workspace UI.
 * `dark` is bound to applicationAppearance.darkMode in main.qml.
 */
QtObject {
    property bool dark: true

    // surfaces, from back to front
    readonly property color background:     dark ? "#0D0F12" : "#F3F4F6"
    readonly property color surface:        dark ? "#121519" : "#FFFFFF"   // header, sidebars, footer
    readonly property color raised:         dark ? "#15181D" : "#FFFFFF"   // cards, plots, popups
    readonly property color control:        dark ? "#1B1F25" : "#F1F3F5"   // inputs, segmented track
    readonly property color hover:          dark ? "#1F242B" : "#E9ECF0"
    readonly property color selected:       dark ? "#262B33" : "#DEE3E9"

    // lines
    readonly property color border:         dark ? "#262B33" : "#E1E4E8"
    readonly property color borderStrong:   dark ? "#2E343D" : "#CDD2D9"
    readonly property color borderDashed:   dark ? "#3A414B" : "#B8BEC7"

    // text
    readonly property color text:           dark ? "#E7EAEE" : "#14171C"
    readonly property color textSecondary:  dark ? "#C9CED6" : "#2E343D"
    readonly property color textMuted:      dark ? "#9BA4B0" : "#5B6470"
    readonly property color textFaint:      dark ? "#8B94A0" : "#6B7480"

    // status
    readonly property color accent:         dark ? "#4CC2FF" : "#0A84D0"
    readonly property color ok:             dark ? "#4ADE80" : "#16A34A"
    readonly property color okBorder:       dark ? "#22573A" : "#A7E3BD"
    readonly property color warn:           dark ? "#F5A524" : "#C77700"
    readonly property color danger:         dark ? "#F87171" : "#DC2626"

    // primary (inverted) button
    readonly property color primaryBackground: text
    readonly property color primaryText:       background

    // geometry
    readonly property int radiusSmall:  5
    readonly property int radius:       7
    readonly property int radiusLarge:  10
    readonly property int controlHeight: 32
    readonly property int spacing:      8

    // type
    readonly property int fontSizeSmall:  11
    readonly property int fontSize:       13
    readonly property int fontSizeLarge:  16
    readonly property string monoFamily: Qt.platform.os === "osx" || Qt.platform.os === "ios" ? "Menlo" :
                                         Qt.platform.os === "windows" ? "Consolas" : "DejaVu Sans Mono"

    /// Human readable shortcut, e.g. "Ctrl+Shift+D" -> "⇧⌘D" on macOS
    function shortcutText(sequence) {
        if (!sequence) {
            return "";
        }
        if (Qt.platform.os !== "osx") {
            return sequence;
        }
        return sequence.replace("Ctrl+Shift+", "⇧⌘").replace("Ctrl+", "⌘").replace("Shift+", "⇧");
    }
}
