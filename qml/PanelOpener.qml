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
import QtQml 2.15

/**
 * Opens settings panels in the workspace inspector (workspace/Inspector.qml).
 * Reached as applicationWindow.properiesbar (the name is kept from the old bottom bar).
 *
 *   open(object, "qrc:/workspace/<Type>Inspector.qml")   show the panel for an object
 *   reset() / clear()                                      close it
 *   currentObject                                          object of the open panel
 */
QtObject {
    property var inspector: null
    property var currentObject: null
    property var currentQml: null

    function open(pushObject, inspectorQml) {
        if (currentObject === pushObject && currentQml === inspectorQml) {
            return;
        }
        reset();
        if (!inspectorQml) {
            console.error("inspector panel not set for", pushObject);
            return;
        }
        currentObject = pushObject;
        currentQml = inspectorQml;
        if (inspector) {
            inspector.show(pushObject, inspectorQml);
        }
    }

    function reset() {
        if (inspector) {
            inspector.clear();
        }
        currentObject = null;
        currentQml = null;
    }

    function clear() {
        reset();
    }
}
