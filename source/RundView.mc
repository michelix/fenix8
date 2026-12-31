import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

// All positions are for a 416 x 416 display (fēnix 8 43 mm) and are scaled to
// the real one. The fonts exist once per display size.
class RundView extends WatchUi.WatchFace {
    // Style ids in resources/configs/watchface.xml.
    private const STYLE_ROUND = 1;
    private const STYLE_NARROW = 2;
    private const STYLE_SERIF = 3;

    private const CENTER = 208;
    private const DATE_Y = 78;
    private const TIME_Y = 159;

    // Always-on mode: the time moves every minute so that no pixel stays lit
    // for more than three minutes (Garmin's burn-in rule for AMOLED).
    private const SLEEP_STEPS = 7;
    private const SLEEP_DX = 9;
    private const SLEEP_DY = 20;

    private var _editing as Boolean;
    private var _configId as WatchFaceConfig.Id?;
    private var _scale as Float;
    private var _fontTime as FontType;
    private var _fontSleep as FontType;
    private var _fontDate as FontType;
    // Names in the language of the watch, see resources*/strings.
    private var _days as Array<String>;
    private var _months as Array<String>;
    private var _dateFormat as String;
    private var _style as Number = STYLE_ROUND;
    private var _dateColor as Number = 0xFF9F43;
    // Time and the values in the gauges.
    private var _textColor as Number = 0xFFFFFF;
    // Gauge i has the complication id i + 1 in resources/configs/watchface.xml.
    private var _gauges as Array<Gauge>;
    // Gauge that the editor draws itself while it is being changed.
    private var _hidden as Number?;
    private var _sleeping as Boolean = false;

    function initialize(editing as Boolean, configId as WatchFaceConfig.Id?) {
        WatchFace.initialize();
        _editing = editing;
        _configId = configId;
        _scale = System.getDeviceSettings().screenWidth / 416.0;
        _days = split(WatchUi.loadResource(Rez.Strings.Days) as String);
        _months = split(WatchUi.loadResource(Rez.Strings.Months) as String);
        var fahrenheit = System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE;
        _dateFormat = WatchUi.loadResource(fahrenheit ? Rez.Strings.DateFormatFahrenheit : Rez.Strings.DateFormat) as String;
        _fontTime = WatchUi.loadResource(Rez.Fonts.TimeRound) as FontType;
        _fontSleep = WatchUi.loadResource(Rez.Fonts.SleepRound) as FontType;
        _fontDate = WatchUi.loadResource(Rez.Fonts.DateRound) as FontType;
        var value = WatchUi.loadResource(Rez.Fonts.ValueRound) as FontType;
        var icon = WatchUi.loadResource(Rez.Fonts.Icon) as FontType;
        _gauges = [
            new Gauge(px(96), px(275), _scale, Complications.COMPLICATION_TYPE_BATTERY, value, icon),
            new Gauge(px(208), px(312), _scale, Complications.COMPLICATION_TYPE_STEPS, value, icon),
            new Gauge(px(320), px(275), _scale, Complications.COMPLICATION_TYPE_HEART_RATE, value, icon)
        ] as Array<Gauge>;
    }

    function onShow() as Void {
        applyConfig(_configId, null);
        if (!_editing) {
            Complications.registerComplicationChangeCallback(method(:onValueChanged));
            subscribe();
        }
    }

    function onHide() as Void {
        if (!_editing) {
            Complications.unsubscribeFromAllUpdates();
            Complications.registerComplicationChangeCallback(null);
        }
    }

    function onValueChanged(id as Complications.Id) as Void {
        WatchUi.requestUpdate();
    }

    // Keeps the values fresh that the gauges read from the system.
    private function subscribe() as Void {
        for (var i = 0; i < _gauges.size(); i++) {
            var type = _gauges[i].getType();
            if (type == Complications.COMPLICATION_TYPE_BODY_BATTERY
                    || type == Complications.COMPLICATION_TYPE_STRESS
                    || type == Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE) {
                try {
                    Complications.subscribeToUpdates(new Complications.Id(type));
                } catch (e instanceof Complications.ComplicationNotFoundException) {
                    // The gauge then shows "--".
                }
            }
        }
    }

    // Takes over what was chosen in the editor. editedType is null if nothing
    // is being edited (any more).
    function applyConfig(configId as WatchFaceConfig.Id?, editedType as WatchFaceConfigType?) as Void {
        var settings = WatchFaceConfig.getSettings(configId);
        if (settings != null) {
            var accent = settings.accentColor;
            if (accent != null && accent.color != null) {
                _dateColor = accent.color as Number;
            }
            var data = settings.complicationColor;
            if (data != null && data.color != null) {
                _textColor = data.color as Number;
                for (var i = 0; i < _gauges.size(); i++) {
                    _gauges[i].setTextColor(_textColor);
                }
            }
            var style = settings.styleId;
            if (style != null && style != _style) {
                loadStyle(style);
            }
            var chosen = settings.complicationSettings;
            if (chosen != null) {
                for (var i = 0; i < chosen.size(); i++) {
                    var index = indexOf(chosen[i].uniqueIdentifier);
                    var id = chosen[i].complicationId;
                    var type = id == null ? null : id.getType();
                    if (index != null && type != null) {
                        _gauges[index].setType(type);
                    }
                }
            }
        }
        if (editedType != WatchUi.WATCH_FACE_CONFIG_TYPE_COMPLICATION) {
            _hidden = null;
        }
        WatchUi.requestUpdate();
    }

    // Only the fonts of the chosen style are kept in memory.
    private function loadStyle(style as Number) as Void {
        var ids = [Rez.Fonts.TimeRound, Rez.Fonts.SleepRound, Rez.Fonts.DateRound, Rez.Fonts.ValueRound] as Array<ResourceId>;
        if (style == STYLE_NARROW) {
            ids = [Rez.Fonts.TimeNarrow, Rez.Fonts.SleepNarrow, Rez.Fonts.DateNarrow, Rez.Fonts.ValueNarrow] as Array<ResourceId>;
        } else if (style == STYLE_SERIF) {
            ids = [Rez.Fonts.TimeSerif, Rez.Fonts.SleepSerif, Rez.Fonts.DateSerif, Rez.Fonts.ValueSerif] as Array<ResourceId>;
        }
        _style = style;
        _fontTime = WatchUi.loadResource(ids[0]) as FontType;
        _fontSleep = WatchUi.loadResource(ids[1]) as FontType;
        _fontDate = WatchUi.loadResource(ids[2]) as FontType;
        var value = WatchUi.loadResource(ids[3]) as FontType;
        for (var i = 0; i < _gauges.size(); i++) {
            _gauges[i].setFont(value);
        }
    }

    function selectGauge(id as Number?) as ComplicationDrawableRef? {
        var index = indexOf(id);
        _hidden = index;
        WatchUi.requestUpdate();
        if (index == null) {
            return null;
        }
        return new WatchUi.ComplicationDrawableRef({
            :drawable => _gauges[index],
            :boundingBox => _gauges[index].getBounds()
        });
    }

    // Touch and hold on a gauge opens the matching part of the watch.
    function onHold(x as Number, y as Number) as Boolean {
        var index = indexOf(gaugeAt(x, y));
        if (index == null) {
            return false;
        }
        try {
            Complications.exitTo(new Complications.Id(_gauges[index].getType()));
        } catch (e instanceof Lang.Exception) {
            // Nothing to open for this value: stay on the watch face.
            System.println("Not opened: " + e.getErrorMessage());
            return false;
        }
        return true;
    }

    // Complication id of the gauge at this point.
    function gaugeAt(x as Number, y as Number) as Number? {
        for (var i = 0; i < _gauges.size(); i++) {
            if (_gauges[i].getBounds().includesPoint(x, y)) {
                return i + 1;
            }
        }
        return null;
    }

    private function indexOf(id as Number?) as Number? {
        return id == null || id < 1 || id > _gauges.size() ? null : id - 1;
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
            var step = clock.min * 2 % SLEEP_STEPS - SLEEP_STEPS / 2;
            drawText(dc, CENTER + step * SLEEP_DX, CENTER + step * SLEEP_DY, _fontSleep, 0xAAAAAA, time);
            return;
        }

        drawText(dc, CENTER, DATE_Y, _fontDate, _dateColor, formatDate());
        drawText(dc, CENTER, TIME_Y, _fontTime, _textColor, time);
        for (var i = 0; i < _gauges.size(); i++) {
            if (i != _hidden) {
                _gauges[i].draw(dc);
            }
        }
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
        return Lang.format(_dateFormat, [_days[(info.day_of_week as Number) - 1], info.day, _months[(info.month as Number) - 1]]);
    }

    private function px(value as Number) as Number {
        return (value * _scale + 0.5).toNumber();
    }

    private function drawText(dc as Dc, x as Number, y as Number, font as FontType, color as Number, text as String) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(px(x), px(y), font, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

// "a,b,c" -> ["a", "b", "c"]
function split(text as String) as Array<String> {
    var parts = [] as Array<String>;
    var rest = text;
    var at = rest.find(",");
    while (at != null) {
        parts.add(rest.substring(0, at) as String);
        rest = rest.substring(at + 1, rest.length()) as String;
        at = rest.find(",");
    }
    parts.add(rest);
    return parts;
}
