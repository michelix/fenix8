import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class KlarApp extends Application.AppBase {
    private var _view as KlarView?;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new KlarView();
        _view = view;
        return [view];
    }

    // Called when the user changes a setting in Garmin Connect.
    function onSettingsChanged() as Void {
        var view = _view;
        if (view != null) {
            view.loadSettings();
        }
        WatchUi.requestUpdate();
    }
}
