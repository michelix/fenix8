import Toybox.Lang;
import Toybox.WatchUi;

class RundDelegate extends WatchUi.WatchFaceDelegate {
    private var _view as RundView;

    function initialize(view as RundView) {
        WatchFaceDelegate.initialize();
        _view = view;
    }

    // Touch and hold.
    function onPress(clickEvent as ClickEvent) as Boolean {
        var at = clickEvent.getCoordinates();
        return _view.changeSlotAt(at[0], at[1]);
    }
}
