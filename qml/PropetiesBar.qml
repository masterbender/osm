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
import QtQuick 2.7
import QtQuick.Controls 2.12

Item {
    property alias stack: propertiesStack
    property var currentObject : null
    property var currentQml : null

    StackView {
        id: propertiesStack
        anchors.fill: parent
        anchors.margins: 5
        initialItem: topView

        replaceEnter: Transition {
            PropertyAnimation {
                property:   "opacity"
                from:       0
                to:         1
                duration:   100
            }
        }
        replaceExit: Transition {
            PropertyAnimation {
                property:   "opacity"
                from:       1
                to:         0
                duration:   100
            }
        }
    }

    Component {
        id: topView

        Label {
            horizontalAlignment: Label.AlignHCenter
            verticalAlignment: Label.AlignVCenter

            text: qsTr("Select an item in the right bar to change its properties")
        }
    }

    /// Inspector item (workspace/Inspector.qml). Panels listed in inspectorPanels open there.
    property var inspector: null
    /// bottom-bar panel -> vertical inspector panel
    readonly property var inspectorPanels: ({
        "qrc:/source/MeasurementProperties.qml": "qrc:/workspace/MeasurementInspector.qml"
    })
    readonly property bool hasContent: currentQml !== null && !inInspector
    property bool inInspector: false

    function open(pushObject, propertiesQml) {
        if (currentObject !== pushObject || currentQml !== propertiesQml) {

            reset();
            currentObject = pushObject;
            currentQml = propertiesQml;
            if (!propertiesQml) {
                console.error("qml not set for ", pushObject);
            } else if (inspector && inspectorPanels[propertiesQml]) {
                inInspector = true;
                inspector.show(pushObject, inspectorPanels[propertiesQml]);
            } else {
                propertiesStack.replace(
                        propertiesQml,
                        {
                            dataObject: pushObject
                        }
                );
            }
        }
        delete pushObject;
    }

    function reset() {
        propertiesStack.clear();
        propertiesStack.push(topView);
        if (inspector) {
            inspector.clear();
        }
        inInspector = false;
        currentObject = null;
        currentQml = null;
    }

    function clear() {
        reset();
    }

    function check() {
        if (!currentObject) {
            reset();
        }
    }
}
