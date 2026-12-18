import Toybox.Lang;
import Toybox.WatchUi;

class SunreefDelegate extends WatchUi.InputDelegate {
    var view as SunreefView;

    function initialize(v as SunreefView) {
        InputDelegate.initialize();
        view=v;
    }

    function onKey(event as WatchUi.KeyEvent) as Boolean {
        var key=event.getKey();
        if(key==WatchUi.KEY_ENTER) {
            view.edit(false);
        } else if(key==WatchUi.KEY_UP || key==WatchUi.KEY_DOWN) {
            view.walk(key==WatchUi.KEY_UP ? 1 : -1);
        } else {
            return false;
        }
        return true;
    }

    function onSwipe(event as WatchUi.SwipeEvent) as Boolean {
        var direction=event.getDirection();
        if(direction==WatchUi.SWIPE_UP || direction==WatchUi.SWIPE_DOWN) {
            view.walk(direction==WatchUi.SWIPE_UP ? 1 : -1);
        } else {
            view.rotate(direction==WatchUi.SWIPE_LEFT ? -90 : 90);
        }
        return true;
    }

    function onTap(event as WatchUi.ClickEvent) as Boolean {
        var point=event.getCoordinates();
        view.tap(point[0],point[1]);
        return true;
    }
}
