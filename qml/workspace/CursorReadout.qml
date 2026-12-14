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
import Theme 1.0

/**
 * Cursor readout for the transfer plots (Magnitude, Phase, Coherence): frequency under the
 * pointer, then magnitude, phase and coherence of one source there, as the plot draws it.
 * The source is the one selected in the sidebar when this plot shows it, otherwise the
 * first visible source on the plot. Refreshes while shown, so live measurements update.
 */
Rectangle {
    id: card

    property var plot: null             // FrequencyBasedPlot
    property real cursorX: 0            // in plot coordinates
    property bool hovered: false

    // set in refresh(): x2v() isn't a notifying property, and zoom or resize must update it
    property real frequency: 0
    property var values: ({ valid: false })
    property var source: null           // Shared::Source the values belong to

    visible: hovered && !!plot
    width: Math.max(150, content.implicitWidth + 20)
    height: content.implicitHeight + 16
    radius: 8
    color: Theme.background
    border.width: 1
    border.color: Theme.borderStrong

    Column {
        id: content
        x: 10
        y: 8
        spacing: 3

        Label {
            text: card.formatFrequency(card.frequency)
            font.family: Theme.monoFamily
            font.pixelSize: 12
            font.weight: Font.Medium
            color: Theme.text
        }
        Row {
            spacing: 8
            visible: card.values.valid === true
            Label {
                id: magnitudeLabel
                text: card.values.valid ? card.signed(card.values.magnitude, 1) + " dB" : ""
                font.family: Theme.monoFamily
                font.pixelSize: 12
                color: card.source && card.source.data ? card.source.data.color : Theme.text
            }
            Label {
                text: card.source && card.source.data ? card.source.data.name : ""
                font.pixelSize: 11
                color: Theme.textFaint
                anchors.baseline: magnitudeLabel.baseline
            }
        }
        Label {
            visible: card.values.valid === true
            text: card.values.valid ?
                      qsTr("%1° · coh %2%").arg(card.signed(card.values.phase, 0)).arg(Math.round(100 * card.values.coherence)) : ""
            font.family: Theme.monoFamily
            font.pixelSize: 12
            color: Theme.textMuted
        }
        Label {
            visible: card.values.valid !== true
            text: qsTr("No visible source with data")
            font.pixelSize: 11
            color: Theme.textFaint
        }
    }

    Timer {
        interval: 100
        repeat: true
        running: card.visible
        triggeredOnStart: true
        onTriggered: card.refresh()
    }
    onCursorXChanged: if (visible) refresh()
    onVisibleChanged: if (visible) refresh()

    function refresh() {
        if (!plot) {
            return;
        }
        frequency = plot.x2v(cursorX);
        if (!(frequency > 0)) {
            source = null;
            values = { valid: false };
            return;
        }
        var candidates = [];
        if (sourceList.selected && sourceList.selected.data) {
            candidates.push(sourceList.selected);
        }
        for (var i = 0; i < sourceList.count; ++i) {
            candidates.push(sourceList.get(i));
        }
        for (var j = 0; j < candidates.length; ++j) {
            var s = candidates[j];
            if (!s || !s.data || !s.data.active || !plot.isSelected(s.uuid)) {
                continue;
            }
            var v = plot.readout(s, frequency);
            if (v.valid) {
                source = s;
                values = v;
                return;
            }
        }
        source = null;
        values = { valid: false };
    }

    function formatFrequency(f) {
        // switch to kHz where Hz would round to 1000 (and show a thousands separator)
        if (f >= 999.5) {
            return Number(f / 1000).toLocaleString(Qt.locale(), 'f', f >= 9995 ? 1 : 2) + " kHz";
        }
        return Number(f).toLocaleString(Qt.locale(), 'f', f >= 99.95 ? 0 : 1) + " Hz";
    }

    /// "+3.2" / "−3.2" with a real minus sign
    function signed(value, decimals) {
        var text = Number(Math.abs(value)).toLocaleString(Qt.locale(), 'f', decimals);
        if (Math.round(Math.abs(value) * Math.pow(10, decimals)) === 0) {
            return text;
        }
        return (value < 0 ? "−" : "+") + text;
    }
}
