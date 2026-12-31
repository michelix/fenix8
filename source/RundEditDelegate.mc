import Toybox.Application.WatchFaceConfig;
import Toybox.Lang;
import Toybox.WatchUi;

// Connects the watch face to Garmin's watch face editor.
class RundEditDelegate extends WatchUi.WatchFaceDelegate {
    private var _view as RundView;

    function initialize(view as RundView) {
        WatchFaceDelegate.initialize();
        _view = view;
    }

    function onWatchFaceConfigEdited(options as {:configId as WatchFaceConfig.Id, :type as WatchFaceConfigType?, :committed as Boolean}) as Void {
        _view.applyConfig(options[:configId] as WatchFaceConfig.Id?, options[:type] as WatchFaceConfigType?);
    }

    // The editor highlights the gauge that is being changed.
    function getComplicationDrawable(complication as ComplicationRef) as Drawable or ComplicationDrawableRef or Null {
        return _view.selectGauge(complication.uniqueIdentifier);
    }

    function onTap(clickEvent as ClickEvent) as Boolean {
        var at = clickEvent.getCoordinates();
        var id = _view.gaugeAt(at[0], at[1]);
        if (id == null) {
            return false;
        }
        setSelectedComplication(id);
        return true;
    }
}
