import Toybox.Application;
import Toybox.Lang;
import Toybox.Position;
import Toybox.Sensor;
import Toybox.Timer;
import Toybox.WatchUi;

class HCI_GOLFApp extends Application.AppBase {

    const FIRST_HOLE = 1;
    const LAST_HOLE  = 5;

    // From the scorecard, holes 1-5
    const PARS  = [4, 3, 4, 4, 3];
    const YARDS = [280, 130, 344, 349, 175];
    const HCPS  = [13, 15, 11, 5, 9];
    const CLUBS = ["Driver", "3 Wood", "5 Iron", "7 Iron", "Wedge", "Putter"];
    const CLUB_YARDS = ["245 yd", "220 yd", "178 yd", "154 yd", "95 yd", ""];
    const DEMO_CARRY = [245, 220, 178, 154, 95];
    const DEMO_GREEN_YARDS = 15;  // distance left after reaching the green
    const MODE_COUNT = 3;
    const DEMO_LAST_HOLE = 3;   // demo round length
    const PUTTER_INDEX = 5;

    // Demo mode: hole 1 played with mock distances instead of GPS.
    var isDemo = false;
    var demoRemaining = 280;
    var demoOnGreen = false;
    var demoShots = 0;
    var demoPutts = 2;
    var demoGreenChoice = 0;   // 0 = YES, 1 = NO
    var demoRoundStrokes = 0;
    var demoRoundPar = 0;
    var demoHoleStrokes = [0, 0, 0, 0, 0];   // strokes per hole, for the round table

    var hole     = 1;
    var gameMode = "mode";
    var selectedModeIndex = 0;
    var selectedClubIndex = 3;
    var model    = null;    // current hole's JSON dictionary
    var lengthYd = null;    // mapped tee-to-green estimate, in yards
    var result   = null;    // GolfGeo.analyze output, from the saved ball position

    // Live GPS, used only when locating the ball
    var gpsLat = null;
    var gpsLon = null;
    var shotStartLat = null;
    var shotStartLon = null;
    var shotYards = null;
    var shotClubName = null;
    var freePlayShotHistory = [];

    // Saved ball per hole (index = hole - 1): [lat, lon] or null
    var balls = [null, null, null, null, null];

    var radius = 200.0;
    var unit   = "yards";
    var timer  = null;
    var motionMode = "start";
    var motionCalibrated = false;
    var motionCalibrationCount = 0;
    var motionPitchTotal = 0.0;
    var motionRollTotal = 0.0;
    var motionPitchBaseline = null;
    var motionRollBaseline = null;
    var motionClubTilt = 0;
    var motionLastSampleTime = 0;

    function initialize() {
        AppBase.initialize();
    }

    // onStart() is called on application start up
    function onStart(state as Dictionary?) as Void {
        Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, method(:onPosition));
        Sensor.registerSensorDataListener(method(:onSensorData), {
            :period => 1,
            :accelerometer => {
                :enabled => true,
                :sampleRate => 25,
                :includePitch => true,
                :includeRoll => true,
                :includeTimestamps => true
            }
        });
        timer = new Timer.Timer();
        timer.start(method(:pollPosition), 1000, true);
    }

    // onStop() is called when your application is exiting
    function onStop(state as Dictionary?) as Void {
        if (timer != null) { timer.stop(); }
        Position.enableLocationEvents(Position.LOCATION_DISABLE, null);
        Sensor.unregisterSensorDataListener();
    }

    // The app opens on the start hole screen
    function getInitialView() as [Views] or [Views, InputDelegates] {
        loadBalls();
        motionMode = "mode";
        return [ new HCI_ModeSelectView(), new HCI_ModeSelectDelegate() ];
    }

    function setMotionMode(mode as String) as Void {
        motionMode = mode;
        motionClubTilt = 0;
    }

    function motionStatusText() as String {
        if (!motionCalibrated && motionMode.equals("clubs")) { return "HOLD STILL..."; }
        return "";
    }

    function returnToStart() as Void {
        if (gameMode.equals("freeplay")) {
            setMotionMode("mode");
        } else {
            setMotionMode("start");
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function returnToModeSelect() as Void {
        isDemo = false;
        gameMode = "mode";
        setMotionMode("mode");
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function changeModeSelection(step as Number) as Void {
        selectedModeIndex = (selectedModeIndex + step + MODE_COUNT) % MODE_COUNT;
        WatchUi.requestUpdate();
    }

    function startSelectedMode() as Void {
        isDemo = false;
        if (selectedModeIndex == 2) {
            gameMode = "demo";
            isDemo = true;
            demoStartRound();
            setMotionMode("start");
            WatchUi.pushView(new HCI_StartHoleView(), new HCI_StartDelegate(), WatchUi.SLIDE_UP);
        } else if (selectedModeIndex == 0) {
            gameMode = "elmwood";
            loadHole();
            setMotionMode("start");
            WatchUi.pushView(new HCI_StartHoleView(), new HCI_StartDelegate(), WatchUi.SLIDE_UP);
        } else {
            gameMode = "freeplay";
            freePlayShotHistory = [];
            resetFreePlayShot();
            setMotionMode("clubs");
            WatchUi.pushView(new HCI_ChooseClubView(), new HCI_ChooseClubDelegate(), WatchUi.SLIDE_UP);
        }
    }

    function isFreePlay() as Boolean {
        return gameMode.equals("freeplay");
    }

    function resetFreePlayShot() as Void {
        result = null;
        shotStartLat = null;
        shotStartLon = null;
        shotYards = null;
        shotClubName = null;
    }

    function continueFreePlay() as Void {
        if (shotYards != null && shotClubName != null) {
            if (freePlayShotHistory.size() < 3) {
                freePlayShotHistory.add([shotYards, shotClubName]);
            } else {
                freePlayShotHistory[0] = freePlayShotHistory[1];
                freePlayShotHistory[1] = freePlayShotHistory[2];
                freePlayShotHistory[2] = [shotYards, shotClubName];
            }
        }
        resetFreePlayShot();
        setMotionMode("clubs");
        WatchUi.switchToView(new HCI_ChooseClubView(), new HCI_ChooseClubDelegate(), WatchUi.SLIDE_RIGHT);
    }

    function modeNameAt(index as Number) as String {
        if (index == 0) { return "ELMWOOD COURSE"; }
        if (index == 1) { return "FREE PLAY"; }
        return "DEMO";
    }

    function onSensorData(data as Sensor.SensorData) as Void {
        var accel = data.accelerometerData;
        if (accel == null || accel.pitch == null || accel.roll == null) { return; }

        var pitches = accel.pitch;
        var rolls = accel.roll;
        var count = pitches.size();
        if (rolls.size() < count) { count = rolls.size(); }
        var timestamps = accel.timestamp;

        for (var i = 0; i < count; i++) {
            var pitch = pitches[i];
            var roll = rolls[i];
            if (pitch == null || roll == null) { continue; }

            var sampleTime = motionLastSampleTime + 40;
            if (timestamps != null && timestamps.size() > i) {
                sampleTime = timestamps[i];
            }
            motionLastSampleTime = sampleTime;

            if (!motionCalibrated) {
                motionPitchTotal += pitch;
                motionRollTotal += roll;
                motionCalibrationCount++;
                if (motionCalibrationCount >= 25) {
                    motionPitchBaseline = motionPitchTotal / motionCalibrationCount;
                    motionRollBaseline = motionRollTotal / motionCalibrationCount;
                    motionCalibrated = true;
                    WatchUi.requestUpdate();
                }
                continue;
            }

            processMotionSample(pitch, roll, sampleTime);
        }
    }

    function processMotionSample(pitch as Float, roll as Float, sampleTime as Number) as Void {
        if (!motionMode.equals("clubs")) { return; }
        var rollDelta = roll - motionRollBaseline;

        if (motionClubTilt == 0) {
            if (rollDelta >= 25.0) {
                motionClubTilt = 1;
                changeClub(1);
            } else if (rollDelta <= -25.0) {
                motionClubTilt = -1;
                changeClub(-1);
            }
        } else if (rollDelta < 12.0 && rollDelta > -12.0) {
            motionClubTilt = 0;
        }
    }

    // ---------------- storage ----------------

    // Reads every saved ball position from storage at startup.
    function loadBalls() as Void {
        for (var i = 0; i < balls.size(); i++) {
            var v = Application.Storage.getValue("ball" + (i + 1).toString());
            if (v instanceof Lang.Array && v.size() == 2) {
                balls[i] = v;
            }
        }
    }

    // Saves the current GPS position as this hole's ball position.
    // Returns false if there is no GPS fix yet.
    function setBallHere() as Boolean {
        if (gpsLat == null || gpsLon == null) { return false; }
        if (shotStartLat != null && shotStartLon != null) {
            var meters = GolfGeo.haversine(shotStartLat, shotStartLon, gpsLat, gpsLon);
            shotYards = (meters / 0.9144 + 0.5).toNumber();
        } else {
            shotYards = null;
        }
        if (gameMode.equals("freeplay")) {
            result = null;
        } else {
            var idx = hole - 1;
            balls[idx] = [gpsLat, gpsLon];
            Application.Storage.setValue("ball" + hole.toString(), balls[idx]);
            recompute();
        }
        return true;
    }

    function recordShot() as Boolean {
        if (gpsLat == null || gpsLon == null) { return false; }
        shotStartLat = gpsLat;
        shotStartLon = gpsLon;
        shotYards = null;
        shotClubName = selectedClubName();
        return true;
    }

    function changeClub(step as Number) as Void {
        selectedClubIndex = selectedClubIndex + step;
        if (selectedClubIndex >= clubCount()) { selectedClubIndex = 0; }
        if (selectedClubIndex < 0) { selectedClubIndex = clubCount() - 1; }
        WatchUi.requestUpdate();
    }

    function selectedClubName() as String {
        return CLUBS[selectedClubIndex];
    }

    // The Putter is only offered in demo mode.
    function clubCount() as Number {
        if (isDemo) { return CLUBS.size(); }
        return CLUBS.size() - 1;
    }

    // ---------------- demo mode ----------------

    // Starts a new demo round at hole 1.
    function demoStartRound() as Void {
        hole = FIRST_HOLE;
        demoRoundStrokes = 0;
        demoRoundPar = 0;
        demoHoleStrokes = [0, 0, 0, 0, 0];
        demoStartHole();
    }

    // Resets the per-hole state for the current hole.
    function demoStartHole() as Void {
        demoRemaining = YARDS[hole - 1];
        demoOnGreen = false;
        demoShots = 0;
        demoPutts = 2;
        demoGreenChoice = 0;
        shotYards = null;
        selectedClubIndex = 3;
    }

    function isPutterSelected() as Boolean {
        return selectedClubIndex == PUTTER_INDEX;
    }

    // Mock shot: the club's carry. If it reaches the green, the ball stops 15 yd from
    // the pin and the shot distance is the distance actually traveled.
    function demoHit() as Void {
        var carry = DEMO_CARRY[selectedClubIndex];
        shotClubName = selectedClubName();
        demoShots++;
        if (carry >= demoRemaining - DEMO_GREEN_YARDS) {
            var traveled = demoRemaining - DEMO_GREEN_YARDS;
            if (traveled < 1) { traveled = demoRemaining; }
            if (traveled > carry) { traveled = carry; }
            shotYards = traveled;
            demoOnGreen = true;
            demoRemaining = DEMO_GREEN_YARDS;
        } else {
            shotYards = carry;
            demoRemaining = demoRemaining - carry;
        }
    }

    function demoDistanceValue() as String {
        return demoRemaining.toString();
    }

    function demoUnitText() as String {
        return "YARDS";
    }

    function demoChangePutts(step as Number) as Void {
        demoPutts = demoPutts + step;
        if (demoPutts > 5) { demoPutts = 1; }
        if (demoPutts < 1) { demoPutts = 5; }
        WatchUi.requestUpdate();
    }

    function demoToggleGreenChoice() as Void {
        demoGreenChoice = 1 - demoGreenChoice;
        WatchUi.requestUpdate();
    }

    function demoStrokes() as Number {
        return demoShots + demoPutts;
    }

    function demoScoreText() as String {
        var strokes = demoStrokes();
        var diff = strokes - PARS[hole - 1];
        if (strokes == 1) { return "HOLE IN ONE"; }
        if (diff <= -3) { return "ALBATROSS"; }
        if (diff == -2) { return "EAGLE"; }
        if (diff == -1) { return "BIRDIE"; }
        if (diff == 0) { return "PAR"; }
        if (diff == 1) { return "BOGEY"; }
        if (diff == 2) { return "DOUBLE BOGEY"; }
        return "+" + diff.toString();
    }

    // Adds the finished hole to the round totals, then shows the next hole or the round summary.
    function demoNextHole() as Void {
        demoHoleStrokes[hole - 1] = demoStrokes();
        demoRoundStrokes += demoStrokes();
        demoRoundPar += PARS[hole - 1];
        if (hole >= DEMO_LAST_HOLE) {
            setMotionMode("round");
            WatchUi.switchToView(new HCI_DemoRoundView(), new HCI_DemoRoundDelegate(), WatchUi.SLIDE_LEFT);
        } else {
            hole++;
            demoStartHole();
            setMotionMode("start");
            WatchUi.switchToView(new HCI_StartHoleView(), new HCI_StartDelegate(), WatchUi.SLIDE_LEFT);
        }
    }

    function demoRoundText() as String {
        var diff = demoRoundStrokes - demoRoundPar;
        if (diff == 0) { return "EVEN PAR"; }
        if (diff > 0) { return "+" + diff.toString(); }
        return diff.toString();
    }

    // Leaves demo mode and returns to the mode menu (Start hole is under the current view).
    function demoExit() as Void {
        isDemo = false;
        gameMode = "mode";
        setMotionMode("mode");
        demoStartRound();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function clubNameAt(index as Number) as String {
        return CLUBS[index];
    }

    function clubYardsAt(index as Number) as String {
        return CLUB_YARDS[index];
    }

    function shotDistanceText() as String {
        if (shotYards == null) { return "SHOT -- YD"; }
        return "SHOT " + shotYards.toString() + " YD";
    }

    function shotYardsValueText() as String {
        if (shotYards == null) { return "--"; }
        return shotYards.toString();
    }

    function freePlayClubText() as String {
        if (shotClubName != null) { return shotClubName; }
        return selectedClubName();
    }

    function freePlayShotCount() as Number {
        return freePlayShotHistory.size();
    }

    function freePlayShotClubAt(index as Number) as String {
        var shot = freePlayShotHistory[index] as Lang.Array;
        return shot[1] as String;
    }

    function freePlayShotYardsAt(index as Number) as Number {
        var shot = freePlayShotHistory[index] as Lang.Array;
        return shot[0] as Number;
    }

    // Removes this hole's saved ball position (useful for testing).
    function clearBall() as Void {
        balls[hole - 1] = null;
        Application.Storage.deleteValue("ball" + hole.toString());
        recompute();
    }

    function hasBall() as Boolean {
        return balls[hole - 1] != null;
    }

    // ---------------- GPS ----------------

    function onPosition(info as Position.Info) as Void {
        if (info.position != null) {
            var deg = info.position.toDegrees();
            gpsLat = deg[0];
            gpsLon = deg[1];
        }
        WatchUi.requestUpdate();
    }

    // The simulator may not deliver repeated events, so also poll once per second.
    function pollPosition() as Void {
        var info = Position.getInfo();
        if (info != null && info.position != null) {
            var deg = info.position.toDegrees();
            gpsLat = deg[0];
            gpsLon = deg[1];
        }
        WatchUi.requestUpdate();
    }

    // ---------------- holes ----------------

    // step = +1 or -1; wraps around the exported holes
    function changeHole(step as Number) as Void {
        hole = hole + step;
        if (hole > LAST_HOLE) { hole = FIRST_HOLE; }
        if (hole < FIRST_HOLE) { hole = LAST_HOLE; }
        shotStartLat = null;
        shotStartLon = null;
        shotYards = null;
        loadHole();
        WatchUi.requestUpdate();
    }

    // Loads only the current hole's file to keep memory low.
    function loadHole() as Void {
        if (hole == 1)      { model = WatchUi.loadResource(Rez.JsonData.hole01); }
        else if (hole == 2) { model = WatchUi.loadResource(Rez.JsonData.hole02); }
        else if (hole == 3) { model = WatchUi.loadResource(Rez.JsonData.hole03); }
        else if (hole == 4) { model = WatchUi.loadResource(Rez.JsonData.hole04); }
        else if (hole == 5) { model = WatchUi.loadResource(Rez.JsonData.hole05); }

        lengthYd = null;
        if (model != null) {
            var m = GolfGeo.playingLineLengthM(GolfGeo.dget(model, "features"));
            if (m != null) { lengthYd = (m / 0.9144 + 0.5).toNumber(); }
        }
        recompute();
    }

    // Distances are measured from the saved ball position, not the watch.
    function recompute() as Void {
        var idx = hole - 1;
        if (model == null || balls[idx] == null) {
            result = null;
            return;
        }
        var b = balls[idx];
        result = GolfGeo.analyze(model, b[0], b[1], radius, unit, false);
    }

    // e.g. "PAR 4 | 280 YD" or "PAR 4 | ~412 YD" when only the mapped estimate is known
    function holeInfoText() as String {
        var idx = hole - 1;

        var parStr = "PAR --";
        if (PARS[idx] > 0) { parStr = "PAR " + PARS[idx].toString(); }

        var ydStr = "-- YD";
        if (YARDS[idx] > 0) {
            ydStr = YARDS[idx].toString() + " YD";
        } else if (lengthYd != null) {
            ydStr = "~" + lengthYd.toString() + " YD";
        }

        return parStr + " | " + ydStr;
    }
}

function getApp() as HCI_GOLFApp {
    return Application.getApp() as HCI_GOLFApp;
}