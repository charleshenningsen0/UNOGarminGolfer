import Toybox.Lang;
import Toybox.WatchUi;

// Start hole screen: SELECT opens club selection; UP/DOWN change the hole.
class HCI_StartDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        getApp().setMotionMode("clubs");
        WatchUi.pushView(new HCI_ChooseClubView(), new HCI_ChooseClubDelegate(), WatchUi.SLIDE_UP);
        return true;
    }

    function onNextPage() as Boolean {
        if (getApp().isDemo) { return true; }
        getApp().changeHole(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        if (getApp().isDemo) { return true; }
        getApp().changeHole(-1);
        return true;
    }

    function onBack() as Boolean {
        getApp().returnToModeSelect();
        return true;
    }
}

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

class HCI_ChooseClubDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        if (getApp().isDemo && getApp().isPutterSelected()) {
            getApp().setMotionMode("putts");
            WatchUi.switchToView(new HCI_DemoPuttView(), new HCI_DemoPuttDelegate(), WatchUi.SLIDE_LEFT);
            return true;
        }
        getApp().setMotionMode("track");
        WatchUi.switchToView(new HCI_TrackShotView(), new HCI_TrackShotDelegate(), WatchUi.SLIDE_LEFT);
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
        getApp().returnToStart();
        return true;
    }
}

class HCI_TrackShotDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        if (getApp().isDemo) {
            getApp().demoHit();
            getApp().setMotionMode("distance");
            WatchUi.switchToView(new HCI_DistanceView(), new HCI_DistanceDelegate(), WatchUi.SLIDE_LEFT);
            return true;
        }
        if (getApp().recordShot()) {
            getApp().setMotionMode("locate");
            WatchUi.switchToView(new HCI_LocateBallView(), new HCI_LocateDelegate(), WatchUi.SLIDE_LEFT);
        }
        return true;
    }

    function onBack() as Boolean {
        getApp().returnToStart();
        return true;
    }
}

// Locate ball screen: SELECT saves the ball position, then shows the distance screen.
class HCI_LocateDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        var app = getApp();
        if (app.setBallHere()) {
            var freePlay = app.isFreePlay();
            app.setMotionMode("distance");
            if (freePlay) {
                WatchUi.switchToView(new HCI_FreePlayDistanceView(), new HCI_FreePlayDistanceDelegate(), WatchUi.SLIDE_LEFT);
            } else {
                WatchUi.switchToView(new HCI_DistanceView(), new HCI_DistanceDelegate(), WatchUi.SLIDE_LEFT);
            }
        }
        return true;
    }

    function onBack() as Boolean {
        getApp().returnToStart();
        return true;
    }
}

// SELECT advances to the next hole; BACK returns to the current hole's start screen.
class HCI_DistanceDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        if (getApp().isDemo) {
            getApp().setMotionMode("green");
            WatchUi.switchToView(new HCI_DemoGreenView(), new HCI_DemoGreenDelegate(), WatchUi.SLIDE_LEFT);
            return true;
        }
        getApp().changeHole(1);
        getApp().setMotionMode("start");
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    function onBack() as Boolean {
        getApp().returnToStart();
        return true;
    }
}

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