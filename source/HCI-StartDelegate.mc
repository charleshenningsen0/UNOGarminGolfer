import Toybox.Lang;
import Toybox.WatchUi;

// Mode select: SELECT opens the chosen mode.
class HCI_ModeSelectDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        getApp().startSelectedMode();
        return true;
    }

    function onNextPage() as Boolean {
        getApp().changeModeSelection(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        getApp().changeModeSelection(-1);
        return true;
    }
}

// Start: UP/DOWN pick the hole, SELECT locates the ball. BACK returns to mode select.
class HCI_StartDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        getApp().goLocate();
        return true;
    }

    function onNextPage() as Boolean {
        getApp().changeHole(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        getApp().changeHole(-1);
        return true;
    }

    function onBack() as Boolean {
        getApp().showModeSelect();
        return true;
    }
}

// Locate: SELECT saves the ball and shows the distance.
class HCI_LocateDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        var app = getApp();
        if (app.saveLocatedBall()) {
            app.goDistance();
        }
        return true;
    }

    function onBack() as Boolean {
        getApp().backFromLocate();
        return true;
    }
}

// Distance: SELECT opens club selection with the recommended club preselected. BACK returns to Start.
class HCI_DistanceDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        getApp().goClubs(true);
        return true;
    }

    function onBack() as Boolean {
        getApp().showStart();
        return true;
    }
}

// Club select: UP/DOWN scroll, SELECT opens Hit. BACK returns to Distance (or mode select in Free Play).
class HCI_ChooseClubDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        getApp().goHit();
        return true;
    }

    function onNextPage() as Boolean {
        getApp().changeClub(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        getApp().changeClub(-1);
        return true;
    }

    function onBack() as Boolean {
        getApp().backFromClubs();
        return true;
    }
}

// Hit: SELECT records the shot start and opens Locate. BACK returns to Club select.
class HCI_TrackShotDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        var app = getApp();
        if (app.recordShotStart()) {
            app.goLocate();
        }
        return true;
    }

    function onBack() as Boolean {
        getApp().goClubs(false);
        return true;
    }
}

// Free Play distance: SELECT or BACK continues to club select.
class HCI_FreePlayDistanceDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        getApp().continueFreePlay();
        return true;
    }

    function onBack() as Boolean {
        getApp().continueFreePlay();
        return true;
    }
}