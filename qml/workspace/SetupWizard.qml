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
import QtQuick.Controls.Material 2.15
import QtQuick.Layouts 1.15
import QtQuick.Dialogs

import Audio 1.0
import Theme 1.0
import "qrc:/elements"
import "qrc:/workspace/Channels.js" as Channels

/**
 * New session wizard: interface → inputs → test signal → review.
 * Listens to every input of the chosen device with an InputProbe (no measurement is created
 * until "Start measuring"), finds the loopback by correlating inputs with the generator, and
 * creates one measurement per mic with the delay already set.
 */
Popup {
    id: wizard

    property var chartsItem                     // Charts, for saving and applying views in templates
    readonly property alias probe: probe

    property int step: 1
    property string deviceId: ""
    property string deviceName: ""
    // per input channel: 0 unused, 1 reference, 2 measurement mic
    property var roles: []
    property var names: []
    property var calibrations: []
    property int presetIndex: 0
    property real signalLevel: -30
    property bool autoDelay: true
    property var pendingEstimates: []

    readonly property var roleLabels: [qsTr("Unused"), qsTr("Reference"), qsTr("Measurement mic")]
    readonly property var presets: [
        { title: qsTr("System tuning · LTW · FIFO 4"),  mode: 7, averageType: 2, average: 4 },
        { title: qsTr("Detailed · 64K · FIFO 4"),       mode: 6, averageType: 2, average: 4 },
        { title: qsTr("Fast · 16K · no averaging"),     mode: 4, averageType: 0, average: 1 },
        { title: qsTr("Keep defaults"),                 mode: -1 }
    ]
    readonly property var signalHints: ({
        "Pink": qsTr("Steady, full range"),
        "White": qsTr("Flat, harsh on tweeters"),
        "Brown": qsTr("Low-frequency heavy"),
        "Sin": qsTr("Single frequency"),
        "SineSweep": qsTr("Best for impulse/IR"),
        "Music-Noise": qsTr("Music-like crest factor"),
        "M-Noise™": qsTr("Music-like crest factor"),
        "MLS+": qsTr("Periodic, fast"),
        "Burst": qsTr("Noise bursts"),
        "SinBurst": qsTr("Sine bursts"),
        "Wav": qsTr("Your own file")
    })

    readonly property var channelNames: probe.channelNames
    readonly property int referenceChannel: roles.indexOf(1)
    readonly property var micChannels: {
        var list = [];
        for (var i = 0; i < roles.length; ++i) {
            if (roles[i] === 2)
                list.push(i);
        }
        return list;
    }
    readonly property bool generatorPlaying: generatorModel.enabled
    readonly property real msPerSample: 1000 / Math.max(1, probe.sampleRate)

    parent: Overlay.overlay
    x: 0
    y: 0
    width: parent ? parent.width : 1200
    height: parent ? parent.height : 800
    modal: true
    focus: true
    padding: 0
    closePolicy: Popup.NoAutoClose

    background: Rectangle { color: Theme.background }

    onOpened: {
        step = 1;
        if (!deviceId) {
            deviceId = inputDevices.rowCount() > 0 ? inputDevices.deviceId(0) : "";
            var first = sourceList.count > 0 ? sourceList.get(0) : null;
            if (first && first.data && first.data.objectName === "Measurement")
                deviceId = first.data.deviceId;
        }
        selectDevice(deviceId);
        probe.active = true;
        reloadTemplates();
    }
    onClosed: {
        probe.active = false;
        fadeIn.stop();
    }

    function selectDevice(id) {
        deviceId = id;
        var row = inputDevices.indexOf(id);
        deviceName = row >= 0 ? inputDevices.data(inputDevices.index(row, 0), 258) : ""; // NameRole
        probe.deviceId = id;
        resetChannels();
    }
    function channelName(i) {
        if (i < 0)
            return qsTr("Loop");
        var name = channelNames[i] || String(i + 1);
        return /^\d+$/.test(name) ? qsTr("In %1").arg(name) : name;
    }
    function formatDb(value) {
        return value <= -139 ? "−∞" : Number(value).toFixed(0).replace("-", "−");
    }
    function setRole(channel, role) {
        var list = roles.slice();
        if (role === 1) {
            for (var i = 0; i < list.length; ++i) {
                if (list[i] === 1)
                    list[i] = 0;
            }
        }
        list[channel] = role;
        roles = list;
    }
    function setName(channel, name) {
        var list = names.slice();
        list[channel] = name;
        names = list;
    }
    function setCalibration(channel, url) {
        var list = calibrations.slice();
        list[channel] = url;
        calibrations = list;
    }
    function resetChannels() {
        var r = [], n = [], c = [];
        for (var i = 0; i < probe.channelCount; ++i) {
            r.push(0);
            n.push("");
            c.push("");
        }
        roles = r;
        names = n;
        calibrations = c;
    }
    function measurementName(channel) {
        if (names[channel])
            return names[channel];
        return qsTr("Mic %1").arg(micChannels.indexOf(channel) + 1);
    }
    function useSignalInputsAsMics() {
        var list = roles.slice();
        for (var i = 0; i < list.length; ++i) {
            if (list[i] === 0 && probe.levels[i] > -60)
                list[i] = 2;
        }
        roles = list;
    }
    //! delay of a mic relative to the reference, in samples; -1 if it is not known yet
    function foundDelay(channel) {
        if (referenceChannel < 0 || !probe.correlating)
            return -1;
        if (probe.correlations[channel] < 0.2 || probe.correlations[referenceChannel] < 0.2)
            return -1;
        return Math.max(0, probe.relativeDelay(channel, referenceChannel));
    }

    function playSignal(play) {
        if (!play) {
            fadeIn.stop();
            generatorModel.enabled = false;
            return;
        }
        fadeIn.stop();
        generatorModel.gain = -90;
        generatorModel.enabled = true;
        fadeIn.to = signalLevel;
        fadeIn.start();
    }
    function mute() {
        fadeIn.stop();
        generatorModel.enabled = false;
    }

    function finish() {
        var preset = presets[presetIndex];
        var created = [];
        var estimates = [];
        for (var k = 0; k < micChannels.length; ++k) {
            var channel = micChannels[k];
            var source = sourceList.addMeasurement();
            var m = source.data;
            m.deviceId = deviceId;
            m.name = measurementName(channel);
            m.dataChanel = channel;
            m.referenceChanel = referenceChannel >= 0 ? referenceChannel : Channels.LOOP;
            if (preset.mode >= 0) {
                m.mode = preset.mode;
                m.averageType = preset.averageType;
                m.average = preset.average;
            }
            if (calibrations[channel]) {
                if (m.loadCalibrationFile(calibrations[channel]))
                    m.calibration = true;
            }
            var delay = foundDelay(channel);
            if (delay >= 0)
                m.delay = delay;
            else if (autoDelay)
                estimates.push(source);
            created.push(source);
        }
        if (created.length)
            sourceList.selectedIndex = sourceList.indexOf(created[0]);
        if (estimates.length) {
            pendingEstimates = estimates;
            estimateTimer.restart();
        }
        close();
    }

    // ---- templates -----------------------------------------------------------------------
    property var templates: []
    function reloadTemplates() {
        try {
            templates = JSON.parse(applicationSettings.value("rigTemplates", "[]"));
        } catch (e) {
            templates = [];
        }
    }
    function saveTemplate(name) {
        var list = templates.slice().filter(function (t) { return t.name !== name; });
        list.push({
            name: name,
            deviceId: deviceId,
            outputDeviceId: generatorModel.deviceId,
            roles: roles,
            names: names,
            calibrations: calibrations.map(function (u) { return String(u); }),
            signalType: generatorModel.type,
            level: signalLevel,
            outputs: generatorModel.channelList,
            preset: presetIndex,
            views: chartsItem ? chartsItem.layoutTypes : []
        });
        applicationSettings.setValue("rigTemplates", JSON.stringify(list));
        templates = list;
    }
    function applyTemplate(t) {
        if (t.deviceId && inputDevices.indexOf(t.deviceId) >= 0)
            selectDevice(t.deviceId);
        else
            resetChannels();
        var count = probe.channelCount;
        roles = (t.roles || []).slice(0, count).concat(roles.slice((t.roles || []).length));
        names = (t.names || []).slice(0, count).concat(names.slice((t.names || []).length));
        calibrations = (t.calibrations || []).slice(0, count).concat(calibrations.slice((t.calibrations || []).length));
        if (t.outputDeviceId && outputDevices.indexOf(t.outputDeviceId) >= 0)
            generatorModel.deviceId = t.outputDeviceId;
        if (t.signalType !== undefined)
            generatorModel.type = t.signalType;
        if (t.level !== undefined)
            signalLevel = t.level;
        if (t.outputs)
            generatorModel.channelList = t.outputs;
        if (t.preset !== undefined)
            presetIndex = t.preset;
        if (t.views && t.views.length && chartsItem)
            chartsItem.applyLayout(t.views);
    }

    InputProbe { id: probe }
    DeviceModel { id: inputDevices; scope: DeviceModel.InputOnly }
    DeviceModel { id: outputDevices; scope: DeviceModel.OutputOnly }

    NumberAnimation {
        id: fadeIn
        target: generatorModel
        property: "gain"
        duration: 2000
        easing.type: Easing.InQuad
    }

    Timer {
        id: estimateTimer
        interval: 3000
        onTriggered: {
            for (var i = 0; i < wizard.pendingEstimates.length; ++i) {
                var m = wizard.pendingEstimates[i].data;
                if (m)
                    m.delay = m.estimated;
            }
            wizard.pendingEstimates = [];
        }
    }

    FileDialog {
        id: calibrationDialog
        property int channel: -1
        title: qsTr("Load calibration file")
        fileMode: FileDialog.OpenFile
        nameFilters: ["Calibration files (*.txt *.cal *.frd *.csv)", "All files (*)"]
        onAccepted: wizard.setCalibration(channel, selectedFile)
    }

    Shortcut {
        sequence: "Esc"
        enabled: wizard.visible
        onActivated: wizard.generatorPlaying ? wizard.mute() : wizard.close()
    }

    // ---- shared pieces -------------------------------------------------------------------
    component StepHeading: ColumnLayout {
        property int number
        property string title
        property string subtitle
        spacing: 6
        Layout.fillWidth: true
        Label { text: qsTr("Step %1 of 4").arg(number); color: Theme.textMuted; font.pixelSize: Theme.fontSize }
        Label { text: title; color: Theme.text; font.pixelSize: 26; font.weight: Font.DemiBold }
        Label {
            visible: text.length > 0
            text: subtitle
            color: Theme.textMuted
            font.pixelSize: Theme.fontSize
            wrapMode: Text.WordWrap
            Layout.preferredWidth: 1
            Layout.fillWidth: true
        }
    }

    component Card: AbstractButton {
        id: card
        property bool selected: false
        property color selectedColor: Theme.accent
        hoverEnabled: true
        padding: 16
        background: Rectangle {
            radius: 12
            color: card.hovered ? Theme.hover : Theme.raised
            border.width: card.selected ? 2 : 1
            border.color: card.selected ? card.selectedColor : Theme.borderStrong
        }
    }

    component Banner: Rectangle {
        id: banner
        property alias text: bannerText.text
        property alias actionText: bannerAction.text
        property color tone: Theme.ok
        signal actionClicked()
        Layout.fillWidth: true
        implicitHeight: bannerRow.implicitHeight + 20
        radius: Theme.radiusLarge
        color: Qt.rgba(tone.r, tone.g, tone.b, 0.10)
        border.color: Qt.rgba(tone.r, tone.g, tone.b, 0.45)
        RowLayout {
            id: bannerRow
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 10
            spacing: 12
            Rectangle { width: 10; height: 10; radius: 5; color: tone }
            Label {
                id: bannerText
                Layout.fillWidth: true
                color: Theme.text
                font.pixelSize: Theme.fontSize
                wrapMode: Text.WordWrap
                Layout.preferredWidth: 1
            }
            PanelButton {
                id: bannerAction
                visible: text.length > 0
                implicitHeight: 32
                variant: "primary"
                onClicked: banner.actionClicked()
            }
        }
    }

    // ---- layout --------------------------------------------------------------------------
    contentItem: RowLayout {
        spacing: 0

        // steps
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 300
            color: Theme.surface
            Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.border }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                anchors.topMargin: 32
                spacing: 24

                ColumnLayout {
                    spacing: 6
                    Layout.fillWidth: true
                    Label {
                        text: qsTr("NEW SESSION")
                        color: Theme.textMuted
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1
                    }
                    Label { text: qsTr("Set up your rig"); color: Theme.text; font.pixelSize: 21; font.weight: Font.DemiBold }
                    Label {
                        text: qsTr("About a minute. You can change everything later in the inspector.")
                        color: Theme.textMuted
                        font.pixelSize: Theme.fontSize
                        wrapMode: Text.WordWrap
                        Layout.preferredWidth: 1
                        Layout.fillWidth: true
                    }
                }

                ColumnLayout {
                    spacing: 4
                    Layout.fillWidth: true
                    Repeater {
                        model: [
                            { title: qsTr("Interface"),
                              sub: wizard.deviceName ? "%1 · %2 kHz".arg(wizard.deviceName).arg(probe.sampleRate / 1000)
                                                     : qsTr("Choose a device") },
                            { title: qsTr("Inputs"),
                              sub: (wizard.referenceChannel >= 0 ? qsTr("%1 reference").arg(wizard.channelName(wizard.referenceChannel))
                                                                 : qsTr("Loop reference")) + " · " + (wizard.micChannels.length === 1 ? qsTr("1 mic") : qsTr("%1 mics").arg(wizard.micChannels.length)) },
                            { title: qsTr("Test signal"),
                              sub: (generatorModel.types[generatorModel.type] || "") + (wizard.generatorPlaying ? " · " + qsTr("playing") : "") },
                            { title: qsTr("Measurements"),
                              sub: qsTr("%1 ready").arg(wizard.micChannels.length) }
                        ]
                        delegate: AbstractButton {
                            id: stepButton
                            readonly property int number: index + 1
                            readonly property bool done: number < wizard.step
                            readonly property bool current: number === wizard.step
                            Layout.fillWidth: true
                            implicitHeight: 54
                            hoverEnabled: true
                            onClicked: wizard.step = number
                            background: Rectangle {
                                radius: 9
                                color: stepButton.current ? Theme.control : (stepButton.hovered ? Theme.hover : "transparent")
                                border.color: stepButton.current ? Theme.borderDashed : "transparent"
                            }
                            contentItem: RowLayout {
                                spacing: 12
                                Rectangle {
                                    Layout.leftMargin: 12
                                    width: 26; height: 26; radius: 13
                                    color: stepButton.done ? Theme.ok : (stepButton.current ? Theme.text : Theme.selected)
                                    Label {
                                        anchors.centerIn: parent
                                        text: stepButton.done ? "✓" : stepButton.number
                                        color: stepButton.done || stepButton.current ? Theme.background : Theme.textMuted
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                    }
                                }
                                ColumnLayout {
                                    spacing: 2
                                    Layout.fillWidth: true
                                    Label { text: modelData.title; color: Theme.text; font.pixelSize: Theme.fontSize; font.weight: Font.DemiBold }
                                    Label {
                                        text: modelData.sub
                                        color: Theme.textMuted
                                        font.pixelSize: Theme.fontSizeSmall + 1
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                        Layout.rightMargin: 8
                                    }
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: templateColumn.implicitHeight + 28
                    radius: Theme.radiusLarge
                    color: Theme.raised
                    border.color: Theme.border
                    ColumnLayout {
                        id: templateColumn
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 6
                        Label { text: qsTr("Start from a template"); color: Theme.text; font.pixelSize: Theme.fontSize; font.weight: Font.DemiBold }
                        Label {
                            text: wizard.templates.length ? qsTr("Re-use I/O, mics and views from a saved rig.")
                                                          : qsTr("No templates yet. Save one on the last step.")
                            color: Theme.textMuted
                            font.pixelSize: Theme.fontSize - 1
                            wrapMode: Text.WordWrap
                            Layout.preferredWidth: 1
                            Layout.fillWidth: true
                        }
                        DropDown {
                            id: templateSelect
                            visible: wizard.templates.length > 0
                            Layout.fillWidth: true
                            model: wizard.templates.map(function (t) { return t.name; })
                            displayText: qsTr("Choose…")
                            onActivated: wizard.applyTemplate(wizard.templates[index])
                        }
                    }
                }
            }
        }

        // current step
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            Flickable {
                id: stepFlick
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: stepStack.implicitHeight + 80
                boundsBehavior: Flickable.StopAtBounds
                ScrollIndicator.vertical: ScrollIndicator {}

                // one page per step; each page sizes itself to its content
                Item {
                    id: stepStack
                    readonly property var pages: [page1, page2, page3, page4]
                    x: 48
                    y: 40
                    width: stepFlick.width - 96
                    implicitHeight: pages[wizard.step - 1].implicitHeight

                    // ---------- step 1: interface ----------
                    ColumnLayout {
                        id: page1
                        width: parent.width
                        visible: wizard.step === 1
                        spacing: 28
                        StepHeading { number: 1; title: qsTr("Choose an audio interface") }

                        Flow {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            spacing: 12
                            Repeater {
                                model: inputDevices
                                delegate: Card {
                                    id: deviceCard
                                    readonly property int inputs: inputDevices.channelNames(index).length
                                    readonly property bool isCurrent: deviceID === wizard.deviceId
                                    width: 280
                                    selected: isCurrent
                                    onClicked: wizard.selectDevice(deviceID)
                                    contentItem: ColumnLayout {
                                        spacing: 8
                                        Label { text: name; color: Theme.text; font.pixelSize: Theme.fontSizeLarge; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
                                        Label { text: deviceCard.inputs === 1 ? qsTr("1 input") : qsTr("%1 inputs").arg(deviceCard.inputs); color: Theme.textMuted; font.pixelSize: Theme.fontSize }
                                        Label {
                                            font.pixelSize: Theme.fontSizeSmall + 1
                                            text: {
                                                if (deviceCard.isCurrent && probe.error)
                                                    return qsTr("Can't open this device");
                                                if (deviceCard.isCurrent && probe.signalCount > 0)
                                                    return probe.signalCount === 1 ? qsTr("Signal on 1 input") : qsTr("Signal on %1 inputs").arg(probe.signalCount);
                                                if (deviceCard.inputs < 2)
                                                    return qsTr("One input: uses the generator as reference");
                                                return deviceCard.isCurrent ? qsTr("No signal") : qsTr("Select to listen");
                                            }
                                            color: deviceCard.isCurrent && probe.error ? Theme.danger
                                                 : (deviceCard.isCurrent && probe.signalCount > 0 ? Theme.ok : Theme.textFaint)
                                        }
                                    }
                                }
                            }
                        }

                        GridLayout {
                            columns: 3
                            columnSpacing: 16
                            rowSpacing: 6
                            Layout.maximumWidth: 760
                            Label { text: qsTr("Sample rate"); color: Theme.textMuted; font.pixelSize: Theme.fontSize }
                            Label { text: qsTr("Buffer"); color: Theme.textMuted; font.pixelSize: Theme.fontSize }
                            Label { text: qsTr("Output device (generator)"); color: Theme.textMuted; font.pixelSize: Theme.fontSize }

                            Label {
                                Layout.preferredWidth: 200
                                text: probe.sampleRate ? qsTr("%1 kHz").arg(probe.sampleRate / 1000) : "—"
                                color: Theme.text
                                font.family: Theme.monoFamily
                                font.pixelSize: Theme.fontSize
                            }
                            Label {
                                Layout.preferredWidth: 200
                                text: qsTr("Set by the system")
                                color: Theme.textFaint
                                font.pixelSize: Theme.fontSize
                            }
                            DropDown {
                                Layout.preferredWidth: 320
                                model: outputDevices
                                textRole: "name"
                                valueRole: "deviceID"
                                currentIndex: outputDevices.indexOf(generatorModel.deviceId)
                                onActivated: generatorModel.deviceId = outputDevices.deviceId(index)
                            }
                            Label {
                                Layout.columnSpan: 3
                                text: qsTr("Sample rate and buffer size come from the system audio settings.")
                                color: Theme.textFaint
                                font.pixelSize: Theme.fontSizeSmall + 1
                            }
                        }
                    }

                    // ---------- step 2: inputs ----------
                    ColumnLayout {
                        id: page2
                        width: parent.width
                        visible: wizard.step === 2
                        spacing: 20
                        StepHeading {
                            number: 2
                            title: qsTr("Assign inputs")
                            subtitle: qsTr("Make some noise and watch the meters. Pick a role for each input that has signal.")
                        }

                        Banner {
                            visible: probe.loopChannel >= 0 && wizard.roles[probe.loopChannel] !== 1
                            text: probe.loopChannel < 0 ? "" :
                                  qsTr("%1 carries the generator signal (%2 ms latency). It's probably your loopback.")
                                  .arg(wizard.channelName(probe.loopChannel))
                                  .arg((probe.lags[probe.loopChannel] * wizard.msPerSample).toFixed(1))
                            actionText: qsTr("Use as reference")
                            onActionClicked: wizard.setRole(probe.loopChannel, 1)
                        }
                        Banner {
                            visible: !wizard.generatorPlaying && wizard.referenceChannel < 0
                            tone: Theme.accent
                            text: qsTr("Play the generator to find the loopback input automatically.")
                            actionText: qsTr("Play pink noise")
                            onActionClicked: {
                                var pink = generatorModel.types.indexOf("Pink");
                                if (pink >= 0)
                                    generatorModel.type = pink;
                                wizard.playSignal(true);
                            }
                        }
                        Banner {
                            visible: wizard.generatorPlaying && probe.correlating && probe.loopChannel < 0 && wizard.referenceChannel < 0
                            tone: Theme.warn
                            text: qsTr("No input carries the generator signal. Without a reference input, measurements compare against the generator directly (Loop).")
                        }

                        Frame {
                            Layout.fillWidth: true
                            padding: 0
                            verticalPadding: 0
                            clip: true
                            background: Rectangle {
                                radius: 12
                                color: "transparent"
                                border.color: Theme.border
                            }

                            ColumnLayout {
                                id: inputTable
                                anchors.left: parent.left
                                anchors.right: parent.right
                                spacing: 0

                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 40
                                    color: Theme.raised
                                    radius: 12
                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 16
                                        anchors.rightMargin: 16
                                        spacing: 16
                                        Repeater {
                                            model: [[qsTr("INPUT"), 90], [qsTr("LEVEL"), -1], [qsTr("ROLE"), 180], [qsTr("MIC AND CALIBRATION"), 300]]
                                            Label {
                                                text: modelData[0]
                                                color: Theme.textMuted
                                                font.pixelSize: Theme.fontSizeSmall
                                                font.weight: Font.DemiBold
                                                font.letterSpacing: 0.8
                                                Layout.preferredWidth: modelData[1] > 0 ? modelData[1] : -1
                                                Layout.fillWidth: modelData[1] < 0
                                            }
                                        }
                                    }
                                }

                                Repeater {
                                    model: probe.channelCount
                                    delegate: Rectangle {
                                        id: inputRow
                                        readonly property int channel: index
                                        readonly property real level: probe.levels[index] !== undefined ? probe.levels[index] : -140
                                        readonly property real peak: probe.peaks[index] !== undefined ? probe.peaks[index] : -140
                                        readonly property int role: wizard.roles[index] || 0
                                        readonly property color meterColor: peak > -6 ? Theme.danger : (level < -60 ? Theme.textFaint : Theme.ok)
                                        Layout.fillWidth: true
                                        implicitHeight: 56
                                        color: "transparent"
                                        Rectangle { width: parent.width; height: 1; color: Theme.border }

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 16
                                            anchors.rightMargin: 16
                                            spacing: 16

                                            Label {
                                                Layout.preferredWidth: 90
                                                text: wizard.channelName(inputRow.channel)
                                                color: Theme.text
                                                font.family: Theme.monoFamily
                                                font.pixelSize: Theme.fontSize
                                                elide: Text.ElideRight
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 10
                                                Rectangle {
                                                    Layout.fillWidth: true
                                                    height: 8
                                                    radius: 4
                                                    color: Theme.selected
                                                    Rectangle {
                                                        height: parent.height
                                                        radius: 4
                                                        width: Math.max(2, parent.width * Math.max(0, Math.min(1, (inputRow.level + 72) / 72)))
                                                        color: inputRow.meterColor
                                                    }
                                                    Rectangle {
                                                        visible: inputRow.peak > -72
                                                        x: parent.width * Math.max(0, Math.min(1, (inputRow.peak + 72) / 72)) - 1
                                                        width: 2
                                                        height: parent.height
                                                        color: inputRow.meterColor
                                                    }
                                                }
                                                Label {
                                                    Layout.preferredWidth: 64
                                                    horizontalAlignment: Text.AlignRight
                                                    text: wizard.formatDb(inputRow.level) + " dBFS"
                                                    color: inputRow.meterColor
                                                    font.family: Theme.monoFamily
                                                    font.pixelSize: Theme.fontSizeSmall
                                                }
                                            }
                                            DropDown {
                                                Layout.preferredWidth: 180
                                                model: wizard.roleLabels
                                                currentIndex: inputRow.role
                                                onActivated: wizard.setRole(inputRow.channel, index)
                                            }
                                            RowLayout {
                                                Layout.preferredWidth: 300
                                                Layout.fillWidth: false
                                                spacing: 8
                                                Label {
                                                    visible: inputRow.role !== 2
                                                    Layout.fillWidth: true
                                                    text: inputRow.role === 1
                                                          ? (probe.loopChannel === inputRow.channel ? qsTr("Loopback, no calibration needed")
                                                                                                    : qsTr("Reference, no calibration needed"))
                                                          : (inputRow.peak > -3 ? qsTr("Clipping risk: lower the preamp gain") : "—")
                                                    color: inputRow.peak > -3 && inputRow.role === 0 ? Theme.danger : Theme.textFaint
                                                    font.pixelSize: Theme.fontSize - 1
                                                    elide: Text.ElideRight
                                                }
                                                PanelTextField {
                                                    visible: inputRow.role === 2
                                                    Layout.fillWidth: true
                                                    placeholderText: wizard.measurementName(inputRow.channel)
                                                    text: wizard.names[inputRow.channel] || ""
                                                    selectByMouse: true
                                                    font.pixelSize: Theme.fontSize
                                                    onTextEdited: wizard.setName(inputRow.channel, text)
                                                }
                                                PanelButton {
                                                    visible: inputRow.role === 2
                                                    implicitHeight: 30
                                                    readonly property string file: String(wizard.calibrations[inputRow.channel] || "")
                                                    text: file ? file.substring(file.lastIndexOf("/") + 1) : qsTr("Calibration…")
                                                    textColor: file ? Theme.ok : Theme.text
                                                    Layout.maximumWidth: 140
                                                    onClicked: {
                                                        calibrationDialog.channel = inputRow.channel;
                                                        calibrationDialog.open();
                                                    }
                                                    ToolTip.visible: hovered
                                                    ToolTip.text: file ? qsTr("%1 (click to change)").arg(file) : qsTr("Load the mic's calibration file")
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        RowLayout {
                            spacing: 12
                            PanelButton {
                                text: qsTr("Use every input with signal as a mic")
                                enabled: probe.signalCount > 0
                                onClicked: wizard.useSignalInputsAsMics()
                            }
                            Label {
                                text: wizard.referenceChannel >= 0
                                      ? qsTr("Reference: %1").arg(wizard.channelName(wizard.referenceChannel))
                                      : qsTr("No reference input: measurements use the generator signal (Loop).")
                                color: Theme.textMuted
                                font.pixelSize: Theme.fontSize
                            }
                        }
                    }

                    // ---------- step 3: test signal ----------
                    ColumnLayout {
                        id: page3
                        width: parent.width
                        visible: wizard.step === 3
                        spacing: 24
                        StepHeading {
                            number: 3
                            title: qsTr("Test signal")
                            subtitle: qsTr("Optional. Skip this if you measure with program material.")
                        }

                        Flow {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            spacing: 10
                            Repeater {
                                model: generatorModel.types
                                delegate: Card {
                                    width: 180
                                    selected: generatorModel.type === index
                                    selectedColor: Theme.warn
                                    onClicked: generatorModel.type = index
                                    contentItem: ColumnLayout {
                                        spacing: 6
                                        Label { text: modelData; color: Theme.text; font.pixelSize: Theme.fontSize; font.weight: Font.DemiBold }
                                        Label {
                                            text: wizard.signalHints[modelData] || ""
                                            color: Theme.textMuted
                                            font.pixelSize: Theme.fontSizeSmall + 1
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                    }
                                }
                            }
                        }

                        RowLayout {
                            spacing: 40
                            Layout.fillWidth: true

                            ColumnLayout {
                                spacing: 10
                                Layout.preferredWidth: 340
                                Layout.fillWidth: false
                                RowLayout {
                                    Label { text: qsTr("Level"); color: Theme.textMuted; font.pixelSize: Theme.fontSize }
                                    Label {
                                        text: Number(wizard.signalLevel).toFixed(0).replace("-", "−") + " dBFS"
                                        color: Theme.text
                                        font.family: Theme.monoFamily
                                        font.pixelSize: Theme.fontSize
                                    }
                                }
                                PanelSlider {
                                    Layout.fillWidth: true
                                    from: -60
                                    to: 0
                                    stepSize: 1
                                    value: wizard.signalLevel
                                    accentColor: Theme.warn
                                    onMoved: {
                                        wizard.signalLevel = value;
                                        if (wizard.generatorPlaying && !fadeIn.running)
                                            generatorModel.gain = value;
                                        else if (fadeIn.running)
                                            fadeIn.to = value;
                                    }
                                }
                                Label {
                                    text: qsTr("Fades in over 2 seconds. Esc mutes it immediately.")
                                    color: Theme.textFaint
                                    font.pixelSize: Theme.fontSizeSmall + 1
                                }
                            }

                            ColumnLayout {
                                spacing: 10
                                Layout.fillWidth: true
                                Label { text: qsTr("Outputs"); color: Theme.textMuted; font.pixelSize: Theme.fontSize }
                                Flow {
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    spacing: 6
                                    Repeater {
                                        model: outputDevices.channelNames(outputDevices.indexOf(generatorModel.deviceId))
                                        delegate: AbstractButton {
                                            id: outputChip
                                            readonly property bool isOn: generatorModel.channelList.indexOf(index) >= 0
                                            implicitHeight: 34
                                            implicitWidth: chipLabel.implicitWidth + 28
                                            hoverEnabled: true
                                            onClicked: {
                                                var list = generatorModel.channelList.slice();
                                                var at = list.indexOf(index);
                                                if (at >= 0)
                                                    list.splice(at, 1);
                                                else
                                                    list.push(index);
                                                generatorModel.channelList = list;
                                            }
                                            background: Rectangle {
                                                radius: Theme.radius
                                                color: outputChip.isOn ? Qt.rgba(Theme.warn.r, Theme.warn.g, Theme.warn.b, 0.12)
                                                                          : (outputChip.hovered ? Theme.hover : "transparent")
                                                border.color: outputChip.isOn ? Theme.warn : Theme.borderStrong
                                            }
                                            contentItem: Label {
                                                id: chipLabel
                                                text: /^\d+$/.test(modelData) ? qsTr("Out %1").arg(modelData) : modelData
                                                color: Theme.text
                                                font.pixelSize: Theme.fontSize
                                                horizontalAlignment: Text.AlignHCenter
                                                verticalAlignment: Text.AlignVCenter
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        PanelButton {
                            implicitHeight: 42
                            text: wizard.generatorPlaying ? qsTr("Stop test signal") : qsTr("Play test signal")
                            textColor: Theme.warn
                            font.weight: Font.DemiBold
                            onClicked: wizard.playSignal(!wizard.generatorPlaying)
                        }
                    }

                    // ---------- step 4: review ----------
                    ColumnLayout {
                        id: page4
                        width: parent.width
                        visible: wizard.step === 4
                        spacing: 24
                        StepHeading {
                            number: 4
                            title: qsTr("Review measurements")
                            subtitle: wizard.micChannels.length === 0
                                      ? qsTr("No inputs are set as measurement mics yet. Go back to step 2 and pick at least one.")
                                      : qsTr("One measurement per mic, all using %1 as reference.")
                                        .arg(wizard.channelName(wizard.referenceChannel))
                        }

                        ColumnLayout {
                            spacing: 8
                            Layout.maximumWidth: 900
                            Layout.fillWidth: true
                            Repeater {
                                model: wizard.micChannels
                                delegate: Rectangle {
                                    id: reviewRow
                                    readonly property int channel: modelData
                                    readonly property int delay: wizard.foundDelay(channel)
                                    readonly property real correlation: probe.correlations[channel] || 0
                                    Layout.fillWidth: true
                                    implicitHeight: 60
                                    radius: Theme.radiusLarge
                                    color: Theme.raised
                                    border.color: Theme.border
                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 16
                                        anchors.rightMargin: 16
                                        spacing: 14
                                        Label {
                                            text: index + 1
                                            color: Theme.textMuted
                                            font.family: Theme.monoFamily
                                            font.pixelSize: Theme.fontSize
                                            Layout.preferredWidth: 16
                                        }
                                        PanelTextField {
                                            Layout.fillWidth: true
                                            text: wizard.measurementName(reviewRow.channel)
                                            selectByMouse: true
                                            font.pixelSize: Theme.fontSize
                                            onTextEdited: wizard.setName(reviewRow.channel, text)
                                        }
                                        Label {
                                            Layout.preferredWidth: 140
                                            text: wizard.channelName(reviewRow.channel) + " ← " + wizard.channelName(wizard.referenceChannel)
                                            color: Theme.textMuted
                                            font.pixelSize: Theme.fontSize
                                            elide: Text.ElideRight
                                        }
                                        Label {
                                            Layout.preferredWidth: 110
                                            text: reviewRow.delay >= 0 ? (reviewRow.delay * wizard.msPerSample).toFixed(2) + " ms"
                                                                       : (wizard.autoDelay ? qsTr("after start") : "—")
                                            color: reviewRow.delay >= 0 ? Theme.text : Theme.textFaint
                                            font.family: Theme.monoFamily
                                            font.pixelSize: Theme.fontSize
                                            ToolTip.visible: delayHover.hovered
                                            ToolTip.text: reviewRow.delay >= 0 ? qsTr("Found by correlating with the generator")
                                                                               : qsTr("Set from the delay finder 3 s after the measurement starts")
                                            HoverHandler { id: delayHover }
                                        }
                                        Label {
                                            Layout.preferredWidth: 90
                                            visible: probe.correlating
                                            text: qsTr("corr %1%").arg(Math.round(reviewRow.correlation * 100))
                                            color: reviewRow.correlation > 0.6 ? Theme.ok : (reviewRow.correlation > 0.2 ? Theme.warn : Theme.textFaint)
                                            font.pixelSize: Theme.fontSize
                                        }
                                    }
                                }
                            }
                        }

                        GridLayout {
                            columns: 2
                            columnSpacing: 24
                            rowSpacing: 6
                            Label { text: qsTr("Analysis preset"); color: Theme.textMuted; font.pixelSize: Theme.fontSize }
                            Label { text: qsTr("Save as template"); color: Theme.textMuted; font.pixelSize: Theme.fontSize }
                            DropDown {
                                Layout.preferredWidth: 320
                                model: wizard.presets.map(function (p) { return p.title; })
                                currentIndex: wizard.presetIndex
                                onActivated: wizard.presetIndex = index
                            }
                            RowLayout {
                                spacing: 8
                                PanelTextField {
                                    id: templateName
                                    Layout.preferredWidth: 220
                                    placeholderText: qsTr("Template name")
                                    selectByMouse: true
                                    font.pixelSize: Theme.fontSize
                                }
                                PanelButton {
                                    implicitHeight: 34
                                    text: qsTr("Save")
                                    enabled: templateName.text.trim().length > 0
                                    onClicked: {
                                        wizard.saveTemplate(templateName.text.trim());
                                        templateName.text = "";
                                    }
                                    ToolTip.visible: hovered
                                    ToolTip.text: qsTr("Saves the device, input roles, mic names, calibration files, test signal, preset and current views")
                                }
                            }
                        }

                        PanelCheckBox {
                            text: qsTr("Find missing delays automatically after start")
                            checked: wizard.autoDelay
                            onToggled: wizard.autoDelay = checked
                            font.pixelSize: Theme.fontSize
                        }
                    }
                }
            }

            // footer
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 76
                color: "transparent"
                Rectangle { x: 48; width: parent.width - 96; height: 1; color: Theme.border }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 48
                    anchors.rightMargin: 48
                    spacing: 12
                    PanelButton {
                        variant: "ghost"
                        text: qsTr("Cancel")
                        textColor: Theme.textMuted
                        onClicked: wizard.close()
                    }
                    Item { Layout.fillWidth: true }
                    PanelButton {
                        implicitHeight: 42
                        text: qsTr("Back")
                        enabled: wizard.step > 1
                        onClicked: wizard.step = Math.max(1, wizard.step - 1)
                    }
                    PanelButton {
                        visible: wizard.step < 4
                        implicitHeight: 42
                        variant: "primary"
                        text: qsTr("Continue")
                        font.weight: Font.DemiBold
                        enabled: wizard.step !== 1 || (wizard.deviceId !== "" && !probe.error)
                        onClicked: wizard.step = Math.min(4, wizard.step + 1)
                    }
                    PanelButton {
                        visible: wizard.step === 4
                        implicitHeight: 42
                        variant: "primary"
                        text: qsTr("Start measuring")
                        font.weight: Font.DemiBold
                        enabled: wizard.micChannels.length > 0
                        onClicked: wizard.finish()
                    }
                }
            }
        }
    }
}
