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

    // Club table, longest to shortest. Carry drives the recommendation.
    const CLUBS      = ["Driver", "3-Wood", "5-Iron", "7-Iron", "Pitching Wedge"];
    const CLUB_CARRY = [190, 170, 133, 118, 88];
    const CLUB_TOTAL = [208, 185, 143, 125, 93];

    var hole     = 1;
    var gameMode = "mode";
    var selectedModeIndex = 0;
    var selectedClubIndex = 2;
    var recommendedClubIndex = -1;   // -1 = no recommendation
    var model    = null;             // current hole's JSON dictionary
    var lengthYd = null;             // mapped tee-to-green estimate, in yards
    var result   = null;             // GolfGeo.analyze output for the saved ball

    // Live GPS
    var gpsLat = null;
    var gpsLon = null;

    // Shot in progress. Set at HIT, completed when the next ball is saved.
    // Keys: "club" (index), "rec" (recommended index or -1), "lat", "lon"
    var shotPending = null;

    // Free Play only
    var shotYards = null;
    var shotClubName = null;
    var freePlayShotHistory = [];

    // Saved ball per hole (index = hole - 1): [lat, lon] or null
    var balls = [null, null, null, null, null];

    // Recorded shots per hole (in memory for now)
    var holeShots = [[], [], [], [], []];

    var radius = 200.0;
    var unit   = "yards";
    var timer  = null;

    var motionMode = "mode";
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

    // The app opens on the mode select screen
    function getInitialView() as [Views] or [Views, InputDelegates] {
        loadBalls();
        motionMode = "mode";
        return [ new HCI_ModeSelectView(), new HCI_ModeSelectDelegate() ];
    }

    // ---------------- motion state ----------------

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

    // ---------------- navigation ----------------

    function showModeSelect() as Void {
        gameMode = "mode";
        shotPending = null;
        setMotionMode("mode");
        WatchUi.switchToView(new HCI_ModeSelectView(), new HCI_ModeSelectDelegate(), WatchUi.SLIDE_RIGHT);
    }

    function showStart() as Void {
        setMotionMode("start");
        WatchUi.switchToView(new HCI_StartHoleView(), new HCI_StartDelegate(), WatchUi.SLIDE_LEFT);
    }

    function goLocate() as Void {
        setMotionMode("locate");
        WatchUi.switchToView(new HCI_LocateBallView(), new HCI_LocateDelegate(), WatchUi.SLIDE_LEFT);
    }

    function goDistance() as Void {
        setMotionMode("distance");
        if (isFreePlay()) {
            WatchUi.switchToView(new HCI_FreePlayDistanceView(), new HCI_FreePlayDistanceDelegate(), WatchUi.SLIDE_LEFT);
        } else {
            WatchUi.switchToView(new HCI_DistanceView(), new HCI_DistanceDelegate(), WatchUi.SLIDE_LEFT);
        }
    }

    // recommend = true preselects the recommended club (used when coming from Distance).
    // recommend = false keeps the current selection (used when coming back from Hit).
    function goClubs(recommend as Boolean) as Void {
        if (isFreePlay()) {
            recommendedClubIndex = -1;
        } else if (recommend) {
            applyRecommendation();
        }
        setMotionMode("clubs");
        WatchUi.switchToView(new HCI_ChooseClubView(), new HCI_ChooseClubDelegate(), WatchUi.SLIDE_UP);
    }

    function goHit() as Void {
        setMotionMode("hit");
        WatchUi.switchToView(new HCI_TrackShotView(), new HCI_TrackShotDelegate(), WatchUi.SLIDE_LEFT);
    }

    function backFromLocate() as Void {
        if (shotPending != null) {
            goHit();
        } else if (isFreePlay()) {
            showModeSelect();
        } else {
            showStart();
        }
    }

    function backFromClubs() as Void {
        if (isFreePlay()) {
            showModeSelect();
        } else {
            goDistance();
        }
    }

    function startSelectedMode() as Void {
        if (selectedModeIndex == 0) {
            gameMode = "elmwood";
            shotPending = null;
            loadHole();
            showStart();
        } else {
            gameMode = "freeplay";
            freePlayShotHistory = [];
            resetFreePlayShot();
            goClubs(false);
        }
    }

    function changeModeSelection(step as Number) as Void {
        selectedModeIndex = (selectedModeIndex + step + 2) % 2;
        WatchUi.requestUpdate();
    }

    function modeNameAt(index as Number) as String {
        if (index == 0) { return "ELMWOOD COURSE"; }
        return "FREE PLAY";
    }

    function isFreePlay() as Boolean {
        return gameMode.equals("freeplay");
    }

    // ---------------- club selection and recommendation ----------------

    // Yards from the golfer's ball to the mapped green center, or null.
    function targetYards() as Number? {
        if (result == null) { return null; }
        var g = GolfGeo.dget(result, "green");
        if (g == null) { return null; }
        var c = GolfGeo.dget(g, "center");
        if (c == null) { return null; }
        return (c + 0.5).toNumber();
    }

    // Shortest club whose carry reaches the target. Falls back to the Driver.
    function recommendClubIndex(target as Number) as Number {
        for (var i = CLUB_CARRY.size() - 1; i >= 0; i--) {
            if (CLUB_CARRY[i] >= target) { return i; }
        }
        return 0;
    }

    function applyRecommendation() as Void {
        var t = targetYards();
        if (t == null) {
            recommendedClubIndex = -1;
            return;
        }
        recommendedClubIndex = recommendClubIndex(t);
        selectedClubIndex = recommendedClubIndex;
    }

    function recommendedClubText() as String {
        if (recommendedClubIndex < 0) { return ""; }
        return "RECOMMENDED: " + CLUBS[recommendedClubIndex].toUpper();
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
        return CLUB_CARRY[index].toString() + " / " + CLUB_TOTAL[index].toString();
    }

    // ---------------- shots ----------------

    function yardsBetween(lat1, lon1, lat2, lon2) as Number {
        var m = GolfGeo.haversine(lat1, lon1, lat2, lon2);
        return (m / 0.9144 + 0.5).toNumber();
    }

    // Called on the Hit screen. Hole mode starts from the saved ball; Free Play uses GPS.
    function recordShotStart() as Boolean {
        var lat = null;
        var lon = null;
        if (!isFreePlay() && balls[hole - 1] != null) {
            var b = balls[hole - 1];
            lat = b[0];
            lon = b[1];
        } else {
            if (gpsLat == null || gpsLon == null) { return false; }
            lat = gpsLat;
            lon = gpsLon;
        }
        shotPending = {
            "club" => selectedClubIndex,
            "rec"  => recommendedClubIndex,
            "lat"  => lat,
            "lon"  => lon
        };
        return true;
    }

    // Called on the Locate screen. Saves the ball and completes any pending shot.
    function saveLocatedBall() as Boolean {
        if (gpsLat == null || gpsLon == null) { return false; }

        if (isFreePlay()) {
            result = null;
            if (shotPending != null) {
                shotYards = yardsBetween(shotPending["lat"], shotPending["lon"], gpsLat, gpsLon);
                shotClubName = CLUBS[shotPending["club"]];
            }
            return true;
        }

        var idx = hole - 1;
        balls[idx] = [gpsLat, gpsLon];
        Application.Storage.setValue("ball" + hole.toString(), balls[idx]);
        if (shotPending != null) {
            recordHoleShot(idx);
        }
        recompute();
        return true;
    }

    function recordHoleShot(idx as Number) as Void {
        var p = shotPending;
        var yards = yardsBetween(p["lat"], p["lon"], gpsLat, gpsLon);
        var rec = p["rec"];
        var recName = "";
        if (rec >= 0) { recName = CLUBS[rec]; }
        holeShots[idx].add({
            "club"        => CLUBS[p["club"]],
            "yards"       => yards,
            "recommended" => recName,
            "changed"     => (rec >= 0 && rec != p["club"])
        });
        shotPending = null;
    }

    function holeShotCount() as Number {
        return holeShots[hole - 1].size();
    }

    function shotDistanceText() as String {
        if (!isFreePlay()) {
            var shots = holeShots[hole - 1];
            if (shots.size() > 0) {
                var last = shots[shots.size() - 1];
                return "SHOT " + last["yards"].toString() + " YD";
            }
        }
        return "SHOT -- YD";
    }

    function shotYardsValueText() as String {
        if (shotYards == null) { return "--"; }
        return shotYards.toString();
    }

    function resetFreePlayShot() as Void {
        result = null;
        shotPending = null;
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
        goClubs(false);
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

    // ---------------- motion ----------------

    // Pitch and roll arrive in degrees (Float arrays, may be null).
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

        // Club scrolling: tilt the wrist left or right on the club screen.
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

        // Raise, hold, lower to advance.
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

    // Raise-hold-lower does the same step as the matching SELECT.
    function advanceMotionFlow() as Void {
        if (motionMode.equals("mode")) {
            startSelectedMode();
        } else if (motionMode.equals("start")) {
            goLocate();
        } else if (motionMode.equals("locate")) {
            if (saveLocatedBall()) { goDistance(); }
        } else if (motionMode.equals("distance")) {
            if (isFreePlay()) {
                continueFreePlay();
            } else {
                goClubs(true);
            }
        } else if (motionMode.equals("clubs")) {
            goHit();
        } else if (motionMode.equals("hit")) {
            if (recordShotStart()) { goLocate(); }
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
        shotPending = null;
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