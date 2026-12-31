import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;

// Selection drawn on the watch face itself. Watch faces may not open system
// menus and only receive touch and hold, so a value is chosen by holding it.
class ChoiceMenu {
    // Same values as in resources/configs/watchface.xml, icons and colors as in Gauge.
    private const TYPES = [
        Complications.COMPLICATION_TYPE_BATTERY,
        Complications.COMPLICATION_TYPE_STEPS,
        Complications.COMPLICATION_TYPE_HEART_RATE,
        Complications.COMPLICATION_TYPE_BODY_BATTERY,
        Complications.COMPLICATION_TYPE_FLOORS_CLIMBED,
        Complications.COMPLICATION_TYPE_CALORIES,
        Complications.COMPLICATION_TYPE_INTENSITY_MINUTES,
        Complications.COMPLICATION_TYPE_STRESS,
        Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE
    ] as Array<Complications.Type>;
    private const ICONS = ["A", "B", "C", "E", "D", "F", "H", "G", "I"] as Array<String>;
    private const LABELS = ["Akku", "Schritte", "Puls", "Body Batt.", "Etagen", "Kalorien", "Intensität", "Stress", "Temp."] as Array<String>;
    private const COLORS = [0x5BD778, 0x4FC3F7, 0xFF5C7A, 0xFFD54A, 0xB79CFF, 0xFF8A4C, 0xF48FD0, 0x4DD0C0, 0xDDE3E6] as Array<Number>;

    // Positions for a 416 x 416 display, scaled like in RundView.
    private const HINT_Y = 32;
    private const FIRST_X = 100;
    private const FIRST_Y = 90;
    private const STEP_X = 108;
    private const STEP_Y = 98;
    private const CIRCLE = 28;
    private const LABEL_Y = 41;

    private var _scale as Float;
    private var _fontIcon as FontType;
    private var _fontLabel as FontType;

    function initialize(scale as Float, fontIcon as FontType, fontLabel as FontType) {
        _scale = scale;
        _fontIcon = fontIcon;
        _fontLabel = fontLabel;
    }

    // Value at this point of the display, null beside the choices.
    function typeAt(x as Number, y as Number) as Complications.Type? {
        for (var i = 0; i < TYPES.size(); i++) {
            var dx = x - px(FIRST_X + i % 3 * STEP_X);
            var dy = y - px(FIRST_Y + 12 + i / 3 * STEP_Y);
            if (dx.abs() <= px(STEP_X / 2) && dy.abs() <= px(STEP_Y / 2)) {
                return TYPES[i];
            }
        }
        return null;
    }

    function draw(dc as Dc, current as Complications.Type) as Void {
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(0xA9B0B4, Graphics.COLOR_TRANSPARENT);
        dc.drawText(px(208), px(HINT_Y), _fontLabel, "Zum Wählen halten", center);
        for (var i = 0; i < TYPES.size(); i++) {
            var x = px(FIRST_X + i % 3 * STEP_X);
            var y = px(FIRST_Y + i / 3 * STEP_Y);
            var chosen = TYPES[i] == current;
            dc.setColor(chosen ? COLORS[i] : 0x26292B, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, px(CIRCLE));
            dc.setColor(chosen ? 0x000000 : COLORS[i], Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, y, _fontIcon, ICONS[i], center);
            dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, y + px(LABEL_Y), _fontLabel, LABELS[i], center);
        }
    }

    private function px(value as Number) as Number {
        return (value * _scale + 0.5).toNumber();
    }
}
