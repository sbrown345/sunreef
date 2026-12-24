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
        if(view.menu.screen!=PLAYING && key!=WatchUi.KEY_ESC) {
            if(key!=WatchUi.KEY_ENTER) { return false; }
            view.menu.next(view);
        } else if(key==WatchUi.KEY_ESC) {
            if(view.menu.screen==TITLE) { return false; }
            view.leave();
        } else if(key==WatchUi.KEY_ENTER) {
            view.edit(false);
        } else if(key==WatchUi.KEY_UP || key==WatchUi.KEY_DOWN) {
            view.walk(key==WatchUi.KEY_UP ? 1 : -1);
        } else {
            return false;
        }
        return true;
    }

    var startX=0;
    var startY=0;
    var startYaw=0;
    const UNDECIDED=0;
    const LOOK=1;
    const WALK=2;
    var axis=UNDECIDED;

    function onDrag(event as WatchUi.DragEvent) as Boolean {
        var point=event.getCoordinates();
        var type=event.getType();
        if(type==WatchUi.DRAG_TYPE_START) {
            startX=point[0];startY=point[1];startYaw=view.yaw;
            axis=UNDECIDED;
            return true;
        }
        var dx=point[0]-startX, dy=point[1]-startY;
        if(axis==UNDECIDED && (dx.abs()>=5 || dy.abs()>=5)) {
            axis=dx.abs()>dy.abs() ? LOOK : WALK;
        }
        if(axis==LOOK) {
            view.look(startYaw+dx/2,type==WatchUi.DRAG_TYPE_STOP);
        }
        return true;
    }

    function onSwipe(event as WatchUi.SwipeEvent) as Boolean {
        var direction=event.getDirection();
        if(axis!=LOOK && (direction==WatchUi.SWIPE_UP || direction==WatchUi.SWIPE_DOWN)) {
            view.walk(direction==WatchUi.SWIPE_UP ? 1 : -1);
        }
        return true;
    }

    function onTap(event as WatchUi.ClickEvent) as Boolean {
        var point=event.getCoordinates();
        if(view.menu.screen==PLAYING) { view.tap(point[0],point[1]); }
        else { view.menu.tap(point[0],point[1],view); }
        return true;
    }
}
