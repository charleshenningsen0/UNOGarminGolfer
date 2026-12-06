import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Demo mode screens: "on the green?" question, putt count, and hole score.

// Shared pill-row drawing, same look as the mode select screen.
function demoDrawRow(dc as Dc, cx as Number, y as Number, label as String, selected as Boolean) as Void {
    var w = dc.getWidth();
    var h = dc.getHeight();
    if (selected) {
        var rowW = dc.getTextWidthInPixels(label, Graphics.FONT_XTINY) + w * 14 / 100;
        var rowH = h * 12 / 100;
        dc.setColor(0xCCFF66, 0x0B0C0A);
        dc.fillRoundedRectangle(cx - rowW / 2, y - rowH / 2, rowW, rowH, rowH / 2);
        dc.setColor(0x0B0C0A, Graphics.COLOR_TRANSPARENT);
    } else {
        dc.setColor(0xF2F2F0, Graphics.COLOR_TRANSPARENT);
    }
    dc.drawText(cx, y, Graphics.FONT_XTINY, label,
        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
}

class HCI_DemoGreenView extends WatchUi.View {

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        var h = dc.getHeight();
        var cx = dc.getWidth() / 2;
        var app = getApp();

        dc.setColor(0x0B0C0A, 0x0B0C0A);
        dc.clear();

        dc.setColor(0x8A8C86, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 22 / 100, Graphics.FONT_XTINY, "SHOT " + app.demoShots.toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(0xF2F2F0, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 34 / 100, Graphics.FONT_XTINY, "ON THE GREEN?",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        demoDrawRow(dc, cx, h * 54 / 100, "YES - PUTT", app.demoGreenChoice == 0);
        demoDrawRow(dc, cx, h * 72 / 100, "NO - NEXT SHOT", app.demoGreenChoice == 1);
    }
}

class HCI_DemoGreenDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onNextPage() as Boolean {
        getApp().demoToggleGreenChoice();
        return true;
    }

    function onPreviousPage() as Boolean {
        getApp().demoToggleGreenChoice();
        return true;
    }

    function onSelect() as Boolean {
        var app = getApp();
        if (app.demoGreenChoice == 0) {
            app.setMotionMode("putts");
            WatchUi.switchToView(new HCI_DemoPuttView(), new HCI_DemoPuttDelegate(), WatchUi.SLIDE_LEFT);
        } else {
            app.setMotionMode("clubs");
            WatchUi.switchToView(new HCI_ChooseClubView(), new HCI_ChooseClubDelegate(), WatchUi.SLIDE_RIGHT);
        }
        return true;
    }

    function onBack() as Boolean {
        getApp().demoExit();
        return true;
    }
}

class HCI_DemoPuttView extends WatchUi.View {

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        var h = dc.getHeight();
        var cx = dc.getWidth() / 2;
        var app = getApp();

        dc.setColor(0x0B0C0A, 0x0B0C0A);
        dc.clear();

        dc.setColor(0x8A8C86, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 20 / 100, Graphics.FONT_XTINY, "HOW MANY PUTTS?",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(0xF2F2F0, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 50 / 100, Graphics.FONT_NUMBER_HOT, app.demoPutts.toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(0xCCFF66, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 78 / 100, Graphics.FONT_XTINY, "UP/DOWN, SELECT",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

class HCI_DemoPuttDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onNextPage() as Boolean {
        getApp().demoChangePutts(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        getApp().demoChangePutts(-1);
        return true;
    }

    function onSelect() as Boolean {
        getApp().setMotionMode("score");
        WatchUi.switchToView(new HCI_DemoScoreView(), new HCI_DemoScoreDelegate(), WatchUi.SLIDE_LEFT);
        return true;
    }

    function onBack() as Boolean {
        getApp().demoExit();
        return true;
    }
}

class HCI_DemoScoreView extends WatchUi.View {

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var app = getApp();

        dc.setColor(0x0B0C0A, 0x0B0C0A);
        dc.clear();

        dc.setColor(0x8A8C86, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 13 / 100, Graphics.FONT_XTINY, "HOLE " + app.hole.toString() + " COMPLETE",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(0xF2F2F0, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 32 / 100, Graphics.FONT_NUMBER_HOT, app.demoStrokes().toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var shotWord = (app.demoShots == 1) ? " SHOT + " : " SHOTS + ";
        var puttWord = (app.demoPutts == 1) ? " PUTT" : " PUTTS";
        dc.setColor(0x8A8C86, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 50 / 100, Graphics.FONT_XTINY,
            "STROKES | PAR " + app.PARS[app.hole - 1].toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(cx, h * 57 / 100, Graphics.FONT_XTINY,
            app.demoShots.toString() + shotWord + app.demoPutts.toString() + puttWord,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(0xCCFF66, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 67 / 100, Graphics.FONT_SMALL, app.demoScoreText(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Next button, same look as START on the hole screen
        var label = "NEXT HOLE";
        if (app.hole >= app.DEMO_LAST_HOLE) { label = "SUMMARY"; }
        var btnW = w * 52 / 100;
        var btnH = h * 11 / 100;
        var btnX = cx - btnW / 2;
        var btnY = h * 78 / 100;
        dc.setColor(0xCCFF66, 0x0B0C0A);
        dc.fillRoundedRectangle(btnX, btnY, btnW, btnH, btnH / 2);
        dc.setColor(0x0B0C0A, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, btnY + btnH / 2, Graphics.FONT_XTINY, label,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

class HCI_DemoScoreDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        getApp().demoNextHole();
        return true;
    }

    function onBack() as Boolean {
        getApp().demoExit();
        return true;
    }
}

class HCI_DemoRoundView extends WatchUi.View {

    const MUTED = 0x8A8C86;
    const WHITE = 0xF2F2F0;
    const LIME  = 0xCCFF66;
    const RED   = 0xFF6655;

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var app = getApp();
        var c1 = w * 32 / 100;   // HOLE column
        var c2 = w * 50 / 100;   // PAR column
        var c3 = w * 68 / 100;   // SCORE column
        var j = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(0x0B0C0A, 0x0B0C0A);
        dc.clear();

        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 13 / 100, Graphics.FONT_XTINY, "ROUND COMPLETE", j);

        // Column headers
        dc.drawText(c1, h * 27 / 100, Graphics.FONT_XTINY, "HOLE", j);
        dc.drawText(c2, h * 27 / 100, Graphics.FONT_XTINY, "PAR", j);
        dc.drawText(c3, h * 27 / 100, Graphics.FONT_XTINY, "SCORE", j);

        // One row per hole
        for (var i = 0; i < app.DEMO_LAST_HOLE; i++) {
            var y = h * (38 + i * 10) / 100;
            var par = app.PARS[i];
            var score = app.demoHoleStrokes[i];
            dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(c1, y, Graphics.FONT_XTINY, (i + 1).toString(), j);
            dc.drawText(c2, y, Graphics.FONT_XTINY, par.toString(), j);
            if (score < par) { dc.setColor(LIME, Graphics.COLOR_TRANSPARENT); }
            else if (score > par) { dc.setColor(RED, Graphics.COLOR_TRANSPARENT); }
            dc.drawText(c3, y, Graphics.FONT_XTINY, score.toString(), j);
        }

        // Divider and total row
        var yLine = h * 66 / 100;
        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawLine(w * 24 / 100, yLine, w * 76 / 100, yLine);
        var yTotal = h * 73 / 100;
        dc.drawText(c1, yTotal, Graphics.FONT_XTINY, "TOTAL", j);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(c2, yTotal, Graphics.FONT_XTINY, app.demoRoundPar.toString(), j);
        dc.drawText(c3, yTotal, Graphics.FONT_XTINY, app.demoRoundStrokes.toString(), j);

        // Result against par
        dc.setColor(LIME, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 86 / 100, Graphics.FONT_XTINY, app.demoRoundText(), j);
    }
}

class HCI_DemoRoundDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        getApp().demoExit();
        return true;
    }

    function onBack() as Boolean {
        getApp().demoExit();
        return true;
    }
}
