import Toybox.Lang;
import Toybox.WatchUi;

// Touch and hold on the running watch face opens the matching part of the watch.
class RundHoldDelegate extends WatchUi.WatchFaceDelegate {
    private var _view as RundView;

    function initialize(view as RundView) {
        WatchFaceDelegate.initialize();
        _view = view;
    }

    function onPress(clickEvent as ClickEvent) as Boolean {
        var at = clickEvent.getCoordinates();
        return _view.onHold(at[0], at[1]);
    }
}
