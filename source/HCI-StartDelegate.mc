import Toybox.Lang;
import Toybox.WatchUi;

// Start hole screen: SELECT opens club selection; UP/DOWN change the hole.
class HCI_StartDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        WatchUi.pushView(new HCI_ChooseClubView(), new HCI_ChooseClubDelegate(), WatchUi.SLIDE_UP);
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
}

class HCI_ChooseClubDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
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
}

class HCI_TrackShotDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        if (getApp().recordShot()) {
            WatchUi.switchToView(new HCI_LocateBallView(), new HCI_LocateDelegate(), WatchUi.SLIDE_LEFT);
        }
        return true;
    }
}

// Locate ball screen: SELECT saves the ball position, then shows the distance screen.
class HCI_LocateDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        if (getApp().setBallHere()) {
            // Replace the locate screen; BACK returns to the start screen.
            WatchUi.switchToView(new HCI_DistanceView(), new HCI_DistanceDelegate(), WatchUi.SLIDE_LEFT);
        }
        // With no GPS fix yet, stay on this screen and try again.
        return true;
    }
}

// SELECT advances to the next hole; BACK returns to the current hole's start screen.
class HCI_DistanceDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        getApp().changeHole(1);
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}