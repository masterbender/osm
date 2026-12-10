/**
 *  OSM
 *  Copyright (C) 2022  Pavel Smokotnin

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

/// Filter source: corner frequency (the type is in its name).
SourceRow {
    propertiesQml: "qrc:/workspace/FilterInspector.qml"
    detail: {
        if (!dataModelData) {
            return "";
        }
        var f = dataModelData.cornerFrequency;
        return f >= 1000 ? Number(f / 1000).toLocaleString(Qt.locale(), 'f', 1) + " kHz" :
                           Math.round(f) + " Hz";
    }
}
