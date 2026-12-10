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
import QtQuick 2.15
import "qrc:/workspace"

/// Standard line (e.g. equal-loudness contour).
SourceRow {
    propertiesQml: "qrc:/workspace/StandardLineInspector.qml"
    // equal-loudness contours show their level; other modes are already in the name
    detail: !dataModelData ? "" :
            dataModelData.mode === 0 ? qsTr("%1 phon").arg(Math.round(dataModelData.loudness)) :
            dataModelData.modes ? dataModelData.modes[dataModelData.mode] : ""
}
