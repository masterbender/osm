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

import OpenSoundMeter 1.0
import Measurement 1.0
import Theme 1.0
import "qrc:/elements"

/// Inspector for a source group (replaces source/GroupProperties.qml): color and name.
InspectorPage {
    id: page
    property var dataObjectData: dataObject.data

    SourceTitle {
        target: page.dataObject
        badge: qsTr("GROUP")
    }

    Hint {
        text: qsTr("Group of %n source(s).", "", page.dataObjectData ? page.dataObjectData.size : 0)
    }

    Hint {
        text: qsTr("Right-click a source in the list to move it into a group or out of it. " +
                   "The group's colour line shows or hides all its sources on the plots.")
    }
}
