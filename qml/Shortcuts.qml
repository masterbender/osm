/**
 *  OSM
 *  Copyright (C) 2020  Pavel Smokotnin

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
import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.3
import QtQuick.Controls.Material 2.1

Popup {
    id: popup
    modal: true
    focus: true
    padding: 25
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    width: 420
    height: applicationWindow.height - popup.padding * 2

    //keeps track of which row (by shortcut id) is currently recording a new key combination
    property string recordingId: ""

    function keyEventToSequence(event) {
        var parts = [];
        if (event.modifiers & Qt.ControlModifier) parts.push("Ctrl");
        if (event.modifiers & Qt.AltModifier) parts.push("Alt");
        if (event.modifiers & Qt.ShiftModifier) parts.push("Shift");
        if (event.modifiers & Qt.MetaModifier) parts.push("Meta");

        var keyString = keyToString(event.key);
        if (!keyString) {
            return "";
        }
        parts.push(keyString);
        return parts.join("+");
    }

    function keyToString(key) {
        //printable keys (letters, digits, punctuation)
        if (key >= Qt.Key_A && key <= Qt.Key_Z) {
            return String.fromCharCode(key);
        }
        if (key >= Qt.Key_0 && key <= Qt.Key_9) {
            return String.fromCharCode(key);
        }
        if (key >= Qt.Key_F1 && key <= Qt.Key_F35) {
            return "F" + (key - Qt.Key_F1 + 1);
        }

        switch (key) {
            case Qt.Key_Escape: return "";
            case Qt.Key_Control:
            case Qt.Key_Shift:
            case Qt.Key_Alt:
            case Qt.Key_Meta:
                return ""; //lone modifier press, wait for a real key
            case Qt.Key_Space: return "Space";
            case Qt.Key_Tab: return "Tab";
            case Qt.Key_Backspace: return "Backspace";
            case Qt.Key_Return:
            case Qt.Key_Enter: return "Return";
            case Qt.Key_Delete: return "Delete";
            case Qt.Key_Home: return "Home";
            case Qt.Key_End: return "End";
            case Qt.Key_PageUp: return "PgUp";
            case Qt.Key_PageDown: return "PgDown";
            case Qt.Key_Left: return "Left";
            case Qt.Key_Right: return "Right";
            case Qt.Key_Up: return "Up";
            case Qt.Key_Down: return "Down";
            case Qt.Key_Comma: return ",";
            case Qt.Key_Period: return ".";
            case Qt.Key_Minus: return "-";
            case Qt.Key_Plus: return "+";
        }
        return "";
    }

    ColumnLayout {
        id: content
        anchors.fill: parent
        spacing: 10

        Label {
            Layout.fillWidth: true
            text: qsTr("Click a shortcut to change it, then press the new key combination")
            wrapMode: Text.WordWrap
            font.italic: true
            opacity: 0.7
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: applicationShortcuts
            section.property: "category"
            section.criteria: ViewSection.FullString
            ScrollIndicator.vertical: ScrollIndicator {}

            section.delegate: Label {
                width: list.width
                topPadding: 16
                bottomPadding: 4
                font.bold: true
                text: section
            }

            delegate: RowLayout {
                width: list.width
                height: 36

                Label {
                    Layout.fillWidth: true
                    text: model.description
                    elide: Text.ElideRight
                }

                Button {
                    id: recordButton
                    Layout.preferredWidth: 130
                    flat: false
                    checkable: false
                    focusPolicy: Qt.StrongFocus
                    highlighted: popup.recordingId === model.id
                    text: popup.recordingId === model.id ? qsTr("press a key…") : (model.sequence.length ? model.sequence : qsTr("none"))
                    onClicked: {
                        popup.recordingId = (popup.recordingId === model.id ? "" : model.id);
                        if (popup.recordingId === model.id) {
                            recordButton.forceActiveFocus();
                        }
                    }

                    Keys.onPressed: {
                        if (popup.recordingId !== model.id) {
                            return;
                        }
                        event.accepted = true;
                        if (event.key === Qt.Key_Escape) {
                            popup.recordingId = "";
                            return;
                        }
                        var newSequence = popup.keyEventToSequence(event);
                        if (!newSequence) {
                            return;
                        }
                        var owner = applicationShortcuts.ownerOf(newSequence, model.id);
                        if (owner) {
                            conflictDialog.pendingId = model.id;
                            conflictDialog.pendingSequence = newSequence;
                            conflictDialog.ownerId = owner;
                            conflictDialog.open();
                        } else {
                            applicationShortcuts.setSequence(model.id, newSequence);
                        }
                        popup.recordingId = "";
                    }
                }

                ToolButton {
                    Layout.preferredWidth: 32
                    text: "↻"
                    enabled: !model.isDefault
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("reset to default (%1)").arg(model.defaultSequence)
                    onClicked: applicationShortcuts.resetToDefault(model.id)
                }
            }
        }

        Button {
            Layout.alignment: Qt.AlignRight
            text: qsTr("Reset all to defaults")
            onClicked: resetAllDialog.open()
        }
    }

    Dialog {
        id: conflictDialog
        property string pendingId: ""
        property string pendingSequence: ""
        property string ownerId: ""

        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        title: qsTr("Shortcut already in use")
        standardButtons: Dialog.Yes | Dialog.No

        Label {
            text: qsTr("\"%1\" is already used by another action.\nAssign it here anyway?").arg(conflictDialog.pendingSequence)
            wrapMode: Text.WordWrap
        }

        onAccepted: {
            applicationShortcuts.setSequence(conflictDialog.ownerId, "");
            applicationShortcuts.setSequence(conflictDialog.pendingId, conflictDialog.pendingSequence);
        }
    }

    Dialog {
        id: resetAllDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        title: qsTr("Reset all shortcuts")
        standardButtons: Dialog.Yes | Dialog.No

        Label {
            text: qsTr("Reset all shortcuts to their default key combinations?")
            wrapMode: Text.WordWrap
        }

        onAccepted: applicationShortcuts.resetAll()
    }
}
