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
 * Header strip above a plot: type selector as the title, a short
 * description, and chips for resolution, y range and target curve.
 * Clicking a chip opens the matching settings in the inspector.
 */
Rectangle {
    id: header
    property string type
    property var plot: null
    property var types: []

    signal typeRequested(string type)
    signal settingsRequested()
    signal targetRequested()

    implicitHeight: 34
    color: Theme.raised

    readonly property bool frequencyBased: ["Magnitude", "Phase", "Group Delay", "Phase Delay",
                                            "Coherence", "Crest Factor"].indexOf(type) >= 0
    readonly property bool showsTarget: type === "Magnitude" || type === "Spectrum"
    readonly property var selectedSource: sourceList && sourceList.selected ? sourceList.selected.data : null

    /// ImpulsePlot.analysis() of the selected source: main peak and strongest reflection
    property var impulse: ({ valid: false })

    Timer {
        interval: 500
        repeat: true
        triggeredOnStart: true
        running: header.type === "Impulse" && header.plot !== null && header.visible
        onTriggered: header.refreshImpulse()
        onRunningChanged: if (!running) header.impulse = { valid: false }
    }

    Connections {
        target: sourceList
        enabled: header.type === "Impulse"
        function onSelectedChanged() { header.refreshImpulse(); }
    }

    function refreshImpulse() {
        var source = sourceList ? sourceList.selected : null;
        // a hidden source isn't on the plot and its impulse isn't updated
        if (!source || !source.data || !source.data.active || !plot || typeof plot.analysis !== "function") {
            impulse = { valid: false };
            return;
        }
        impulse = plot.analysis(source);
    }

    /// "1,23": fixed decimals in the user's locale
    function fixed(value, decimals) {
        return Number(value).toLocaleString(Qt.locale(), 'f', decimals);
    }

    function reflectionText() {
        if (!impulse.reflection) {
            return qsTr(" · no clear reflection");
        }
        var level = Math.round(impulse.reflectionLevel);
        return qsTr(" · reflection +%1 ms, %2 dB")
                .arg(fixed(impulse.reflectionDelay, 1))
                .arg(level < 0 ? "−" + (-level) : String(level));
    }

    /// "−24", "+12", "0.5": typographic minus, optional plus sign
    function number(value, plus) {
        var digits = Math.abs(value) >= 10 || Number.isInteger(value) ? 0 : 1;
        var text = Math.abs(value).toFixed(digits);
        if (value < 0 && Number(text) !== 0) {
            return "−" + text;
        }
        return (plus && value > 0 ? "+" : "") + text;
    }

    function rangeText() {
        if (!plot || plot.ymin === undefined || type === "Spectrogram" || type === "Nyquist") {
            return "";
        }
        var unit = plot.yLabel || "";
        // phase and delay plots keep their range in internal units (e.g. radians); yScale converts
        var scale = plot.yScale || 1;
        var low = plot.ymin * scale, high = plot.ymax * scale;
        if (unit === "°" && Math.abs(low + high) < 1e-6) {
            return "±" + number(high, false) + "°";
        }
        var plus = low < 0;
        var separator = unit === "°" ? "" : " ";
        return number(high, plus) + " … " + number(low, plus) + (unit ? separator + unit : "");
    }

    function resolutionText() {
        if (!plot || !plot.pointsPerOctave) {
            return "";
        }
        return "1/" + plot.pointsPerOctave + " oct";
    }

    function subtitle() {
        if (!plot) {
            return "";
        }
        switch (type) {
        case "Magnitude":
            return [plot.mode === 1 ? qsTr("linear") : plot.mode === 2 ? qsTr("impedance") : "",
                    plot.invert ? qsTr("inverted") : "",
                    plot.coherence ? qsTr("coherence-weighted") : ""].filter(Boolean).join(" · ");
        case "Phase":
        case "Group Delay":
        case "Phase Delay":
        case "Crest Factor":
            return plot.coherence ? qsTr("coherence-weighted") : "";
        case "Spectrum":
            return [[qsTr("dBFS"), qsTr("SPL"), qsTr("phon")][plot.scale] || "",
                    plot.pointsPerOctave ? qsTr("bands") : ""].filter(Boolean).join(" · ");
        case "Impulse":
            return plot.mode === 1 ? qsTr("log") : "";
        case "Level":
            return [plot.type, plot.curve, plot.time].filter(Boolean).join(" · ");
        }
        return "";
    }

    readonly property var chips: {
        var list = [];
        var resolution = resolutionText();
        if (resolution) {
            list.push({ text: resolution, target: false });
        }
        var range = rangeText();
        if (range) {
            list.push({ text: range, target: false });
        }
        if (showsTarget && targetTraceModel && targetTraceModel.active && targetTraceModel.show) {
            var name = targetTraceModel.presets[targetTraceModel.preset] || qsTr("on");
            list.push({ text: qsTr("Target: %1").arg(name), target: true });
        }
        return list;
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 8
        spacing: 8

        DropDown {
            id: title
            Layout.preferredWidth: implicitContentWidth + leftPadding + rightPadding
            implicitHeight: 26
            leftPadding: 6
            rightPadding: 22
            font.weight: Font.DemiBold
            model: header.types
            currentIndex: header.types.indexOf(header.type)
            onActivated: header.typeRequested(header.types[index])
            background: Rectangle {
                radius: Theme.radiusSmall
                color: title.pressed || title.popup.visible ? Theme.selected :
                       title.hovered ? Theme.hover : "transparent"
            }
            indicator: Chevron {
                x: title.width - width - 8
                y: (title.height - height) / 2
                opacity: title.hovered || title.popup.visible ? 1 : 0.6
            }
            ToolTip.visible: hovered && !popup.visible
            ToolTip.delay: 600
            ToolTip.text: qsTr("Change plot type")
        }

        // impulse/step follow the selected source: name it in its colour
        Label {
            visible: (header.type === "Impulse" || header.type === "Step") && header.selectedSource !== null
            text: header.selectedSource ? header.selectedSource.name : ""
            color: header.selectedSource ? header.selectedSource.color : Theme.textMuted
            font.pixelSize: 12
            elide: Text.ElideRight
            Layout.maximumWidth: 180
        }

        // also the spacer that pushes the chips to the right
        Label {
            text: header.subtitle()
            color: Theme.textFaint
            font.pixelSize: 12
            elide: Text.ElideRight
            Layout.fillWidth: true
            Layout.minimumWidth: 0
        }

        // "peak at 1,23 ms · reflection +4,2 ms, −16 dB"
        RowLayout {
            visible: header.type === "Impulse" && header.impulse.valid === true
            spacing: 0
            Label {
                text: qsTr("peak at ")
                color: Theme.textMuted
                font.pixelSize: 12
            }
            Label {
                text: header.impulse.valid ? qsTr("%1 ms").arg(header.fixed(header.impulse.peakTime, 2)) : ""
                color: Theme.text
                font.family: Theme.monoFamily
                font.pixelSize: 12
            }
            Label {
                text: header.impulse.valid ? header.reflectionText() : ""
                color: Theme.textMuted
                font.pixelSize: 12
            }
        }

        Repeater {
            model: header.chips
            delegate: AbstractButton {
                id: chip
                hoverEnabled: true
                implicitHeight: 24
                implicitWidth: chipLabel.implicitWidth + 16
                onClicked: modelData.target ? header.targetRequested() : header.settingsRequested()
                ToolTip.visible: hovered
                ToolTip.delay: 600
                ToolTip.text: modelData.target ? qsTr("Target curve settings") : qsTr("Plot settings")

                background: Rectangle {
                    radius: Theme.radiusSmall + 1
                    color: chip.down ? Theme.selected : chip.hovered ? Theme.hover : "transparent"
                    border.width: 1
                    border.color: Theme.borderStrong
                }
                contentItem: Label {
                    id: chipLabel
                    text: modelData.text
                    font.pixelSize: 12
                    color: chip.hovered ? Theme.text : Theme.textMuted
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }
}
