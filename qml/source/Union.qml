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
import Theme 1.0
import "qrc:/workspace"

/// Math source: shows the colours of the sources it combines.
SourceRow {
    id: union
    propertiesQml: "qrc:/workspace/UnionInspector.qml"

    Repeater {
        model: union.dataModelData ? union.dataModelData.count : 0

        Rectangle {
            property var source: union.dataModelData ? union.dataModelData.getSource(index) : null
            width: 6
            height: 6
            radius: 2
            color: source && source.data ? source.data.color : Theme.borderDashed

            Connections {
                target: union.dataModelData
                function onModelChanged() {
                    source = union.dataModelData.getSource(index);
                }
            }
        }
    }
}
