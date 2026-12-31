import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

// All positions are for a 416 x 416 display (fēnix 8 43 mm) and are scaled to
// the real one. The fonts exist once per display size.
class RundView extends WatchUi.WatchFace {
    enum {
        SLOT_OFF,
        SLOT_BATTERY,
        SLOT_STEPS,
        SLOT_HEART,
        SLOT_FLOORS,
        SLOT_BODY
    }

    private const DAYS = ["So", "Mo", "Di", "Mi", "Do", "Fr", "Sa"] as Array<String>;
    private const MONTHS = ["Jan", "Feb", "Mär", "Apr", "Mai", "Jun", "Jul", "Aug", "Sep", "Okt", "Nov", "Dez"] as Array<String>;

    private const CENTER = 208;
    private const DATE_Y = 78;
    private const TIME_Y = 159;
    private const SLOT_X = [96, 208, 320] as Array<Number>;
    private const SLOT_Y = [275, 312, 275] as Array<Number>;
    private const SLOT_KEYS = ["LeftSlot", "MiddleSlot", "RightSlot"] as Array<String>;
    // Order in which touch and hold steps through the values.
    private const CYCLE = [SLOT_BATTERY, SLOT_STEPS, SLOT_HEART, SLOT_BODY, SLOT_FLOORS] as Array<Number>;
    private const TOUCH_RADIUS = 60;
    private const RADIUS = 39;
    private const PEN = 8;

    // Always-on mode: the time moves every minute so that no pixel stays lit
    // for more than three minutes (Garmin's burn-in rule for AMOLED).
    private const SLEEP_STEPS = 7;
    private const SLEEP_DX = 9;
    private const SLEEP_DY = 20;

    private var _scale as Float;
    private var _fontTime as FontType;
    private var _fontSleep as FontType;
    private var _fontDate as FontType;
    private var _fontValue as FontType;
    private var _fontIcon as FontType;
    private var _dateColor as Number = 0xFF9F43;
    private var _slots as Array<Number> = [1, 2, 3] as Array<Number>;
    private var _sleeping as Boolean = false;

    function initialize() {
        WatchFace.initialize();
        _scale = System.getDeviceSettings().screenWidth / 416.0;
        _fontTime = WatchUi.loadResource(Rez.Fonts.Time) as FontType;
        _fontSleep = WatchUi.loadResource(Rez.Fonts.Sleep) as FontType;
        _fontDate = WatchUi.loadResource(Rez.Fonts.Date) as FontType;
        _fontValue = WatchUi.loadResource(Rez.Fonts.Value) as FontType;
        _fontIcon = WatchUi.loadResource(Rez.Fonts.Icon) as FontType;
        loadSettings();
    }

    function loadSettings() as Void {
        _dateColor = readNumber("DateColor", 0xFF9F43);
        _slots = [
            readNumber("LeftSlot", SLOT_BATTERY),
            readNumber("MiddleSlot", SLOT_STEPS),
            readNumber("RightSlot", SLOT_HEART)
        ] as Array<Number>;
    }

    // Touch and hold on a gauge: show the next value there and remember it.
    // Returns false if no gauge was hit.
    function changeSlotAt(x as Number, y as Number) as Boolean {
        x = (x / _scale).toNumber();
        y = (y / _scale).toNumber();
        for (var i = 0; i < 3; i++) {
            var dx = x - SLOT_X[i];
            var dy = y - SLOT_Y[i];
            if (dx * dx + dy * dy <= TOUCH_RADIUS * TOUCH_RADIUS) {
                // indexOf gives -1 for an empty slot, which leads to the first value.
                var next = CYCLE[(CYCLE.indexOf(_slots[i]) + 1) % CYCLE.size()];
                _slots[i] = next;
                Application.Properties.setValue(SLOT_KEYS[i], next);
                WatchUi.requestUpdate();
                return true;
            }
        }
        return false;
    }

    private function readNumber(key as String, fallback as Number) as Number {
        var value = Application.Properties.getValue(key);
        return value instanceof Number ? value : fallback;
    }

    function onEnterSleep() as Void {
        _sleeping = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _sleeping = false;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);

        var clock = System.getClockTime();
        var settings = System.getDeviceSettings();
        var time = formatTime(clock.hour, clock.min, settings.is24Hour);
        if (_sleeping && settings.requiresBurnInProtection) {
            drawSleep(dc, time, clock.min);
            return;
        }

        drawText(dc, CENTER, DATE_Y, _fontDate, _dateColor, formatDate());
        drawText(dc, CENTER, TIME_Y, _fontTime, 0xFFFFFF, time);
        for (var i = 0; i < 3; i++) {
            drawSlot(dc, SLOT_X[i], SLOT_Y[i], _slots[i]);
        }
    }

    private function drawSleep(dc as Dc, time as String, minute as Number) as Void {
        var step = minute * 2 % SLEEP_STEPS - SLEEP_STEPS / 2;
        drawText(dc, CENTER + step * SLEEP_DX, CENTER + step * SLEEP_DY, _fontSleep, 0xAAAAAA, time);
    }

    private function formatTime(hour as Number, minute as Number, is24Hour as Boolean) as String {
        if (!is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        return hour + ":" + minute.format("%02d");
    }

    private function formatDate() as String {
        var info = Time.Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        return DAYS[(info.day_of_week as Number) - 1] + " " + info.day + ". " + MONTHS[(info.month as Number) - 1];
    }

    private function px(value as Number) as Number {
        return (value * _scale + 0.5).toNumber();
    }

    private function drawText(dc as Dc, x as Number, y as Number, font as FontType, color as Number, text as String) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(px(x), px(y), font, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawSlot(dc as Dc, x as Number, y as Number, slot as Number) as Void {
        if (slot == SLOT_BATTERY) {
            var battery = System.getSystemStats().battery;
            drawGauge(dc, x, y, battery.format("%d"), battery / 100.0, 0x5BD778, 0x193C22, "A");
        } else if (slot == SLOT_STEPS) {
            var info = ActivityMonitor.getInfo();
            drawGauge(dc, x, y, formatSteps(info.steps), share(info.steps, info.stepGoal), 0x4FC3F7, 0x163745, "B");
        } else if (slot == SLOT_HEART) {
            var rate = heartRate();
            // The arc runs from 40 to 190 beats per minute.
            var part = rate == null ? 0.0 : (rate - 40) / 150.0;
            drawGauge(dc, x, y, rate == null ? "--" : rate.toString(), part, 0xFF5C7A, 0x471A22, "C");
        } else if (slot == SLOT_FLOORS) {
            var info = ActivityMonitor.getInfo();
            var floors = info.floorsClimbed;
            drawGauge(dc, x, y, floors == null ? "--" : floors.toString(), share(floors, info.floorsClimbedGoal), 0xB79CFF, 0x332C47, "D");
        } else if (slot == SLOT_BODY) {
            var body = bodyBattery();
            drawGauge(dc, x, y, body == null ? "--" : body.toString(), share(body, 100), 0xFFD54A, 0x473C15, "E");
        }
    }

    private function share(value as Number?, goal as Number?) as Float {
        return value == null || goal == null || goal <= 0 ? 0.0 : value.toFloat() / goal;
    }

    // 940 -> "940", 6400 -> "6,4k", 12800 -> "12k"
    private function formatSteps(steps as Number?) as String {
        if (steps == null) {
            return "--";
        }
        if (steps < 1000) {
            return steps.toString();
        }
        if (steps < 10000) {
            return (steps / 1000) + "," + (steps % 1000 / 100) + "k";
        }
        return (steps / 1000) + "k";
    }

    private function bodyBattery() as Number? {
        var sample = SensorHistory.getBodyBatteryHistory({:period => 1}).next();
        var value = sample == null ? null : sample.data;
        return value == null ? null : value.toNumber();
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

    private function drawGauge(dc as Dc, x as Number, y as Number, value as String, part as Float, color as Number, track as Number, icon as String) as Void {
        drawArc(dc, x, y, 1.0, track);
        if (part > 0.0) {
            drawArc(dc, x, y, part > 1.0 ? 1.0 : part, color);
        }
        drawText(dc, x, y, _fontValue, 0xFFFFFF, value);
        drawText(dc, x, y + 34, _fontIcon, color, icon);
    }

    // 270 degree arc, open at the bottom, with round ends.
    private function drawArc(dc as Dc, x as Number, y as Number, part as Float, color as Number) as Void {
        var end = 225.0 - 270.0 * part;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(px(PEN));
        if (part * 270.0 >= 1.0) {
            dc.drawArc(px(x), px(y), px(RADIUS), Graphics.ARC_CLOCKWISE, 225, end < 0.0 ? end + 360.0 : end);
        }
        drawCap(dc, x, y, 225.0);
        drawCap(dc, x, y, end);
    }

    private function drawCap(dc as Dc, x as Number, y as Number, degrees as Float) as Void {
        var angle = Math.toRadians(degrees);
        var radius = px(RADIUS);
        dc.fillCircle(px(x) + radius * Math.cos(angle), px(y) - radius * Math.sin(angle), px(PEN) / 2.0);
    }
}
