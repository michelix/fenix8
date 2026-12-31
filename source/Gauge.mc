import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

// One round gauge: a value, an icon and a 270 degree arc.
class Gauge extends WatchUi.Drawable {
    private const BOX = 94;
    private const RADIUS = 39;
    private const PEN = 8;
    private const ICON_Y = 34;

    private var _scale as Float;
    private var _fontValue as FontType;
    private var _fontIcon as FontType;
    private var _type as Complications.Type;
    private var _textColor as Number = 0xFFFFFF;
    private var _decimal as String;

    // centerX and centerY are pixels on the real display.
    function initialize(centerX as Number, centerY as Number, scale as Float, type as Complications.Type, fontValue as FontType, fontIcon as FontType) {
        var size = (BOX * scale).toNumber();
        Drawable.initialize({
            :locX => centerX - size / 2,
            :locY => centerY - size / 2,
            :width => size,
            :height => size
        });
        _scale = scale;
        _type = type;
        _fontValue = fontValue;
        _fontIcon = fontIcon;
        _decimal = WatchUi.loadResource(Rez.Strings.Decimal) as String;
    }

    function getType() as Complications.Type {
        return _type;
    }

    function setType(type as Complications.Type) as Void {
        _type = type;
    }

    function setFont(font as FontType) as Void {
        _fontValue = font;
    }

    function setTextColor(color as Number) as Void {
        _textColor = color;
    }

    function getBounds() as Graphics.BoundingBox {
        var box = new Graphics.BoundingBox();
        box.addRectangle(locX.toNumber(), locY.toNumber(), width.toNumber(), height.toNumber());
        return box;
    }

    function draw(dc as Dc) as Void {
        var info = ActivityMonitor.getInfo();
        switch (_type) {
            case Complications.COMPLICATION_TYPE_BATTERY:
                var battery = System.getSystemStats().battery;
                drawGauge(dc, battery.format("%d"), battery / 100.0, 0x5BD778, 0x193C22, "A");
                break;
            case Complications.COMPLICATION_TYPE_STEPS:
                drawGauge(dc, formatSteps(info.steps), share(info.steps, info.stepGoal), 0x4FC3F7, 0x163745, "B");
                break;
            case Complications.COMPLICATION_TYPE_HEART_RATE:
                var rate = heartRate();
                // The arc runs from 40 to 190 beats per minute.
                drawGauge(dc, asText(rate), rate == null ? 0.0 : (rate - 40) / 150.0, 0xFF5C7A, 0x471A22, "C");
                break;
            case Complications.COMPLICATION_TYPE_FLOORS_CLIMBED:
                drawGauge(dc, asText(info.floorsClimbed), share(info.floorsClimbed, info.floorsClimbedGoal), 0xB79CFF, 0x332C47, "D");
                break;
            case Complications.COMPLICATION_TYPE_BODY_BATTERY:
                var body = systemValue(_type);
                drawGauge(dc, asText(body), share(body, 100), 0xFFD54A, 0x473C15, "E");
                break;
            case Complications.COMPLICATION_TYPE_CALORIES:
                // Without a goal the ring is simply closed.
                drawGauge(dc, asText(info.calories), 1.0, 0xFF8A4C, 0x472715, "F");
                break;
            case Complications.COMPLICATION_TYPE_STRESS:
                var stress = systemValue(_type);
                drawGauge(dc, asText(stress), share(stress, 100), 0x4DD0C0, 0x163A36, "G");
                break;
            case Complications.COMPLICATION_TYPE_INTENSITY_MINUTES:
                var week = info.activeMinutesWeek;
                var minutes = week == null ? null : week.total;
                drawGauge(dc, asText(minutes), share(minutes, info.activeMinutesWeekGoal), 0xF48FD0, 0x44283A, "H");
                break;
            case Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE:
                var celsius = systemValue(_type);
                var text = "--";
                if (celsius != null) {
                    var fahrenheit = System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE;
                    text = (fahrenheit ? celsius * 9 / 5 + 32 : celsius) + "°";
                }
                drawGauge(dc, text, 1.0, 0xDDE3E6, 0x3E4041, "I");
                break;
        }
    }

    // Values that only the system knows. Null if there is none right now.
    private function systemValue(type as Complications.Type) as Number? {
        try {
            var value = Complications.getComplication(new Complications.Id(type)).value;
            if (value instanceof Number) {
                return value;
            }
            if (value instanceof Float) {
                return Math.round(value).toNumber();
            }
        } catch (e instanceof Complications.ComplicationNotFoundException) {
            // Not offered on this watch or not in this mode.
        }
        return null;
    }

    private function heartRate() as Number? {
        var activity = Activity.getActivityInfo();
        if (activity != null && activity.currentHeartRate != null) {
            return activity.currentHeartRate;
        }
        var sample = ActivityMonitor.getHeartRateHistory(1, true).next();
        if (sample != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
            return sample.heartRate;
        }
        return null;
    }

    private function asText(value as Number?) as String {
        return value == null ? "--" : value.toString();
    }

    private function share(value as Number?, goal as Number?) as Float {
        return value == null || goal == null || goal <= 0 ? 0.0 : value.toFloat() / goal;
    }

    // 940 -> "940", 6400 -> "6,4k", 12800 -> "12k"
    private function formatSteps(steps as Number?) as String {
        if (steps == null || steps < 1000) {
            return asText(steps);
        }
        if (steps < 10000) {
            return (steps / 1000) + _decimal + (steps % 1000 / 100) + "k";
        }
        return (steps / 1000) + "k";
    }

    private function px(value as Number) as Number {
        return (value * _scale + 0.5).toNumber();
    }

    private function drawGauge(dc as Dc, value as String, part as Float, color as Number, track as Number, icon as String) as Void {
        // The editor may move the drawable, so everything follows locX and locY.
        var x = (locX + width / 2).toNumber();
        var y = (locY + height / 2).toNumber();
        drawArc(dc, x, y, 1.0, track);
        if (part > 0.0) {
            drawArc(dc, x, y, part > 1.0 ? 1.0 : part, color);
        }
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(_textColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, _fontValue, value, center);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + px(ICON_Y), _fontIcon, icon, center);
    }

    // 270 degree arc, open at the bottom, with round ends.
    private function drawArc(dc as Dc, x as Number, y as Number, part as Float, color as Number) as Void {
        var end = 225.0 - 270.0 * part;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(px(PEN));
        if (part * 270.0 >= 1.0) {
            dc.drawArc(x, y, px(RADIUS), Graphics.ARC_CLOCKWISE, 225, end < 0.0 ? end + 360.0 : end);
        }
        drawCap(dc, x, y, 225.0);
        drawCap(dc, x, y, end);
    }

    private function drawCap(dc as Dc, x as Number, y as Number, degrees as Float) as Void {
        var angle = Math.toRadians(degrees);
        var radius = px(RADIUS);
        dc.fillCircle(x + radius * Math.cos(angle), y - radius * Math.sin(angle), px(PEN) / 2.0);
    }
}
