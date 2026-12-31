import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class RundApp extends Application.AppBase {
    private var _view as RundView?;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new RundView();
        _view = view;
        return [view, new RundDelegate(view)];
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
