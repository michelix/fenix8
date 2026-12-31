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
    private const DAYS = ["So", "Mo", "Di", "Mi", "Do", "Fr", "Sa"] as Array<String>;
    private const MONTHS = ["Jan", "Feb", "Mär", "Apr", "Mai", "Jun", "Jul", "Aug", "Sep", "Okt", "Nov", "Dez"] as Array<String>;

    private const CENTER = 208;
    private const DATE_Y = 78;
    private const TIME_Y = 159;

    // Always-on mode: the time moves every minute so that no pixel stays lit
    // for more than three minutes (Garmin's burn-in rule for AMOLED).
    private const SLEEP_STEPS = 7;
    private const SLEEP_DX = 9;
    private const SLEEP_DY = 20;

    private const MENU_TIMEOUT = 15000;

    private var _editing as Boolean;
    private var _configId as WatchFaceConfig.Id?;
    private var _scale as Float;
    private var _fontTime as FontType;
    private var _fontSleep as FontType;
    private var _fontDate as FontType;
    private var _dateColor as Number = 0xFF9F43;
    // Gauge i has the complication id i + 1 in resources/configs/watchface.xml.
    private var _gauges as Array<Gauge>;
    // Gauge that the editor draws itself while it is being changed.
    private var _hidden as Number?;
    private var _sleeping as Boolean = false;
    private var _menu as ChoiceMenu;
    // Gauge whose menu is open, and since when (milliseconds).
    private var _menuGauge as Number?;
    private var _menuSince as Number = 0;

    function initialize(editing as Boolean, configId as WatchFaceConfig.Id?) {
        WatchFace.initialize();
        _editing = editing;
        _configId = configId;
        _scale = System.getDeviceSettings().screenWidth / 416.0;
        _fontTime = WatchUi.loadResource(Rez.Fonts.Time) as FontType;
        _fontSleep = WatchUi.loadResource(Rez.Fonts.Sleep) as FontType;
        _fontDate = WatchUi.loadResource(Rez.Fonts.Date) as FontType;
        var value = WatchUi.loadResource(Rez.Fonts.Value) as FontType;
        var icon = WatchUi.loadResource(Rez.Fonts.Icon) as FontType;
        _menu = new ChoiceMenu(_scale, icon, WatchUi.loadResource(Rez.Fonts.Label) as FontType);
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

    // Touch and hold: on a gauge it opens the menu, in the menu it chooses.
    // Beside the choices it closes the menu without a change.
    function onHold(x as Number, y as Number) as Boolean {
        var open = _menuGauge;
        if (open == null) {
            var index = indexOf(gaugeAt(x, y));
            if (index == null) {
                return false;
            }
            _menuGauge = index;
            _menuSince = System.getTimer();
        } else {
            _menuGauge = null;
            var type = _menu.typeAt(x, y);
            if (type != null && type != _gauges[open].getType()) {
                _gauges[open].setType(type);
                save(open, type);
                Complications.unsubscribeFromAllUpdates();
                subscribe();
            }
        }
        WatchUi.requestUpdate();
        return true;
    }

    // Stores the choice where Garmin's editor keeps it too.
    private function save(index as Number, type as Complications.Type) as Void {
        var settings = WatchFaceConfig.getSettings(null);
        var chosen = settings == null ? null : settings.complicationSettings;
        if (settings == null || chosen == null) {
            return;
        }
        for (var i = 0; i < chosen.size(); i++) {
            if (indexOf(chosen[i].uniqueIdentifier) == index) {
                chosen[i].complicationId = new Complications.Id(type);
            }
        }
        try {
            WatchFaceConfig.setSettings(null, settings);
        } catch (e instanceof Lang.Exception) {
            // The choice then lasts until the watch face restarts.
            System.println("Not saved: " + e.getErrorMessage());
        }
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
        _menuGauge = null;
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

        var open = _menuGauge;
        if (open != null) {
            if (System.getTimer() - _menuSince < MENU_TIMEOUT) {
                _menu.draw(dc, _gauges[open].getType());
                return;
            }
            _menuGauge = null;
        }

        drawText(dc, CENTER, DATE_Y, _fontDate, _dateColor, formatDate());
        drawText(dc, CENTER, TIME_Y, _fontTime, 0xFFFFFF, time);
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
        return DAYS[(info.day_of_week as Number) - 1] + " " + info.day + ". " + MONTHS[(info.month as Number) - 1];
    }

    private function px(value as Number) as Number {
        return (value * _scale + 0.5).toNumber();
    }

    private function drawText(dc as Dc, x as Number, y as Number, font as FontType, color as Number, text as String) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(px(x), px(y), font, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
