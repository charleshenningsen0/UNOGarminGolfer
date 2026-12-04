import Toybox.Lang;
import Toybox.WatchUi;

// Start hole screen: SELECT opens club selection; UP/DOWN change the hole.
class HCI_StartDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        getApp().advanceFlow();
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
        getApp().advanceFlow();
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
        getApp().advanceFlow();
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
        getApp().advanceFlow();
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
        getApp().advanceFlow();
        return true;
    }

    function onBack() as Boolean {
        getApp().returnToStart();
        return true;
    }
}