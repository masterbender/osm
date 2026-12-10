/**
 *  OSM
 *  Copyright (C) 2019  Pavel Smokotnin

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
import QtQuick 2.0
import QtQuick.Controls 2.2
import Theme 1.0

Item {
    id: floatspinbox
    property real min : 0.0
    property real max : 1.0
    property alias from: floatspinbox.min
    property alias to: floatspinbox.max
    property real value : 0.0
    property int decimals: 2
    property real step : 0.1
    property real scale : 1.0
    property string tooltiptext
    property bool editable: true
    property bool indicators: true
    property bool background: true
    property int implicitWidth: 120
    property int fontSize: Theme.fontSize
    property int bottomPadding: 0

    property string units: ""
    width: spinbox.width
    height: spinbox.height
    implicitHeight: spinbox.implicitHeight

    /*
    Emitted when the user changes the value (steppers, wheel, keys, typed text).
    `value` itself is never assigned from inside, so a `value: data.x` binding
    keeps following data changed elsewhere (palette, remote, other panels).
    Write the data in onValueModified, not in onValueChanged.
    */
    signal valueModified(real value)

    onValueChanged: spinbox.updateValue()
    onScaleChanged: spinbox.updateValue()
    onDecimalsChanged: spinbox.updateValue()
    onUnitsChanged: spinbox.refreshText()

    SelectableSpinBox {
        id: spinbox
        property bool completed: false
        implicitWidth: floatspinbox.implicitWidth
        anchors.fill: parent
        font.pixelSize: fontSize
        bottomPadding: floatspinbox.bottomPadding
        indicators: floatspinbox.indicators

        /*
        value changes before a component is completed while applying limits (from and to)
        so we have to stop this event until the component is completed
        */
        Component.onCompleted: function() {
            completed = true;
            value = Math.round(floatspinbox.value * floatspinbox.scale * Math.pow(10, floatspinbox.decimals));

            if (!floatspinbox.background) {
                spinbox.background = null
            }
        }

        function updateValue() {
            if (!completed) {
                return;
            }
            var newValue = Math.round(floatspinbox.value * floatspinbox.scale * Math.pow(10, floatspinbox.decimals));
            if (spinbox.value != newValue) {
                spinbox.value = newValue;
            }
        }

        // displayText only follows value changes; step away and back to redraw the units
        function refreshText() {
            if (!completed) {
                return;
            }
            var v = spinbox.value;
            spinbox.value = (v + 1 <= Math.max(spinbox.from, spinbox.to)) ? v + 1 : v - 1;
            spinbox.value = v;
        }

        onValueModified: {
            floatspinbox.valueModified(value / (floatspinbox.scale * Math.pow(10, floatspinbox.decimals)));
            // show what the data accepted (it may clamp or ignore the edit)
            updateValue();
        }
        // a new range can clamp the shown value: take it from the outer value again
        onFromChanged: updateValue()
        onToChanged: updateValue()
        from:       Math.round(floatspinbox.min * floatspinbox.scale * Math.pow(10, floatspinbox.decimals))
        to:         Math.round(floatspinbox.max * floatspinbox.scale * Math.pow(10, floatspinbox.decimals))
        stepSize:   Math.round(floatspinbox.step * Math.pow(10, floatspinbox.decimals))
        Keys.onPressed: {
            if (event.modifiers & Qt.ShiftModifier) {
                stepSize = Math.round(floatspinbox.step * Math.pow(10, floatspinbox.decimals)) / 10;
            }
        }
        Keys.onReleased: {
            stepSize = Math.round(floatspinbox.step * Math.pow(10, floatspinbox.decimals));
        }
        editable:   floatspinbox.editable
        ToolTip.visible: (tooltiptext ? hovered : false)
        ToolTip.text: floatspinbox.tooltiptext

        validator: DoubleValidator {
            bottom: Math.min(spinbox.from, spinbox.to)
            top:  Math.max(spinbox.from, spinbox.to)
        }

        textFromValue: function(value, locale) {
            return Number(value / Math.pow(10, floatspinbox.decimals)).
                   toLocaleString(locale, 'f', floatspinbox.decimals) +
                   floatspinbox.units;
        }

        valueFromText: function(text, locale) {
            let fromLocal = 0;
            text = text.replace(floatspinbox.units, "");
            try {
                fromLocal = Number.fromLocaleString(locale, text);
            } catch (e) {}

            text = text.replace
            return fromLocal * Math.pow(10, floatspinbox.decimals)
        }
    }
}
