import Toybox.Application;
import Toybox.Application.WatchFaceConfig;
import Toybox.Lang;
import Toybox.WatchUi;

class RundApp extends Application.AppBase {
    private var _editing as Boolean = false;
    private var _configId as WatchFaceConfig.Id?;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        if (state != null && state[:launchedFromWatchFaceSettingsEditor] == true) {
            _editing = true;
            _configId = state[:configId] as WatchFaceConfig.Id?;
        }
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new RundView(_editing, _configId);
        // Outside the editor all touches and buttons are left to the watch.
        return _editing ? [view, new RundEditDelegate(view)] : [view];
    }
}
