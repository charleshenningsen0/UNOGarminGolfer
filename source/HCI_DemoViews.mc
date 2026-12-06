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
        var h = dc.getHeight();
        var cx = dc.getWidth() / 2;
        var app = getApp();

        dc.setColor(0x0B0C0A, 0x0B0C0A);
        dc.clear();

        dc.setColor(0x8A8C86, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 16 / 100, Graphics.FONT_XTINY, "HOLE 1 COMPLETE",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(0xF2F2F0, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 40 / 100, Graphics.FONT_NUMBER_HOT, app.demoStrokes().toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(0x8A8C86, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 60 / 100, Graphics.FONT_XTINY,
            "STROKES | PAR " + app.PARS[0].toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(cx, h * 68 / 100, Graphics.FONT_XTINY,
            app.demoShots.toString() + " SHOTS + " + app.demoPutts.toString() + " PUTTS",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(0xCCFF66, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 80 / 100, Graphics.FONT_SMALL, app.demoScoreText(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

class HCI_DemoScoreDelegate extends WatchUi.BehaviorDelegate {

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
