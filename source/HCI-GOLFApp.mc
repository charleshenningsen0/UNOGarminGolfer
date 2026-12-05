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
    const CLUBS = ["Driver", "3 Wood", "5 Iron", "7 Iron", "Wedge"];
    const CLUB_YARDS = ["245 yd", "220 yd", "178 yd", "154 yd", "95 yd"];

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
    var motionArmHoldStart = null;
    var motionArmPeak = 0.0;
    var motionArmReady = false;
    var motionArmDropStart = null;
    var motionArmDropOrigin = 0.0;
    var motionMustReturnToNeutral = false;
    var motionCooldownUntil = 0;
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
        motionArmHoldStart = null;
        motionArmPeak = 0.0;
        motionArmReady = false;
        motionArmDropStart = null;
        motionArmDropOrigin = 0.0;
        motionMustReturnToNeutral = false;
        motionClubTilt = 0;
    }

    function motionStatusText() as String {
        if (!motionCalibrated) { return "CALIBRATING - HOLD STILL"; }
        return "RAISE, HOLD, LOWER TO ADVANCE";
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
        gameMode = "mode";
        setMotionMode("mode");
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function changeModeSelection(step as Number) as Void {
        selectedModeIndex = (selectedModeIndex + step + 2) % 2;
        WatchUi.requestUpdate();
    }

    function startSelectedMode() as Void {
        if (selectedModeIndex == 0) {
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
        return "FREE PLAY";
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
        var pitchDelta = pitch - motionPitchBaseline;
        if (pitchDelta < 0) { pitchDelta = -pitchDelta; }
        var rollDelta = roll - motionRollBaseline;

        if (motionMustReturnToNeutral) {
            if (sampleTime >= motionCooldownUntil && pitchDelta < 15.0) {
                motionMustReturnToNeutral = false;
                motionArmHoldStart = null;
                motionArmPeak = 0.0;
                motionArmReady = false;
                motionArmDropStart = null;
            }
            return;
        }

        if (motionMode.equals("clubs")) {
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
            return;
        }

        if (pitchDelta >= 35.0) {
            if (motionArmHoldStart == null) {
                motionArmHoldStart = sampleTime;
                motionArmPeak = pitchDelta;
                motionArmReady = false;
            } else {
                if (pitchDelta > motionArmPeak) { motionArmPeak = pitchDelta; }
                if (sampleTime - motionArmHoldStart >= 700) { motionArmReady = true; }
            }
        } else if (pitchDelta < 20.0 && !motionArmReady) {
            motionArmHoldStart = null;
            motionArmPeak = 0.0;
        }

        if (motionArmReady && pitchDelta <= motionArmPeak - 5.0) {
            if (motionArmDropStart == null) {
                motionArmDropStart = sampleTime;
                motionArmDropOrigin = motionArmPeak;
            } else if (sampleTime - motionArmDropStart > 450) {
                motionArmHoldStart = null;
                motionArmPeak = 0.0;
                motionArmReady = false;
                motionArmDropStart = null;
            } else if (motionArmDropOrigin - pitchDelta >= 25.0) {
                advanceMotionFlow();
                motionMustReturnToNeutral = true;
                motionCooldownUntil = sampleTime + 1000;
            }
        } else {
            motionArmDropStart = null;
        }
    }

    function advanceMotionFlow() as Void {
        if (motionMode.equals("mode")) {
            startSelectedMode();
        } else if (motionMode.equals("start")) {
            setMotionMode("clubs");
            WatchUi.pushView(new HCI_ChooseClubView(), new HCI_ChooseClubDelegate(), WatchUi.SLIDE_UP);
        } else if (motionMode.equals("clubs")) {
            setMotionMode("track");
            WatchUi.switchToView(new HCI_TrackShotView(), new HCI_TrackShotDelegate(), WatchUi.SLIDE_LEFT);
        } else if (motionMode.equals("track")) {
            if (!recordShot()) { return; }
            setMotionMode("locate");
            WatchUi.switchToView(new HCI_LocateBallView(), new HCI_LocateDelegate(), WatchUi.SLIDE_LEFT);
        } else if (motionMode.equals("locate")) {
            if (!setBallHere()) { return; }
            setMotionMode("distance");
            if (gameMode.equals("freeplay")) {
                WatchUi.switchToView(new HCI_FreePlayDistanceView(), new HCI_FreePlayDistanceDelegate(), WatchUi.SLIDE_LEFT);
            } else {
                WatchUi.switchToView(new HCI_DistanceView(), new HCI_DistanceDelegate(), WatchUi.SLIDE_LEFT);
            }
        } else if (motionMode.equals("distance")) {
            if (gameMode.equals("freeplay")) {
                continueFreePlay();
            } else {
                setMotionMode("start");
                changeHole(1);
                WatchUi.popView(WatchUi.SLIDE_RIGHT);
            }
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
        if (selectedClubIndex >= CLUBS.size()) { selectedClubIndex = 0; }
        if (selectedClubIndex < 0) { selectedClubIndex = CLUBS.size() - 1; }
        WatchUi.requestUpdate();
    }

    function selectedClubName() as String {
        return CLUBS[selectedClubIndex];
    }

    function clubCount() as Number {
        return CLUBS.size();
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