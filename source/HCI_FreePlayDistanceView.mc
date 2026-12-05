import Toybox.Graphics;
import Toybox.WatchUi;

class HCI_FreePlayDistanceView extends WatchUi.View {

    const BG    = 0x0B0C0A;
    const LIME  = 0xCCFF66;
    const WHITE = 0xF2F2F0;
    const MUTED = 0x8A8C86;

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        var app = getApp();
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;

        dc.setColor(BG, BG);
        dc.clear();

        dc.setColor(LIME, BG);
        dc.drawText(cx, h * 9 / 100, Graphics.FONT_XTINY,
            "CLUB: " + app.freePlayClubText().toUpper(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(MUTED, BG);
        dc.drawText(cx, h * 21 / 100, Graphics.FONT_XTINY, "SHOT DISTANCE",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(WHITE, BG);
        dc.drawText(cx, h * 39 / 100, Graphics.FONT_NUMBER_MEDIUM, app.shotYardsValueText(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(LIME, BG);
        dc.drawText(cx, h * 52 / 100, Graphics.FONT_XTINY, "YARDS",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(MUTED, BG);
        dc.drawText(cx, h * 63 / 100, Graphics.FONT_XTINY, "PREVIOUS SHOTS",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var shotCount = app.freePlayShotCount();
        if (shotCount == 0) {
            dc.drawText(cx, h * 75 / 100, Graphics.FONT_XTINY, "NO PREVIOUS SHOTS",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            var rowCount = shotCount;
            if (rowCount > 3) { rowCount = 3; }
            for (var i = 0; i < rowCount; i++) {
                var shotIndex = shotCount - i - 1;
                var y = h * (70 + i * 7) / 100;
                dc.drawText(w * 15 / 100, y, Graphics.FONT_XTINY,
                    app.freePlayShotClubAt(shotIndex),
                    Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
                dc.drawText(w * 85 / 100, y, Graphics.FONT_XTINY,
                    app.freePlayShotYardsAt(shotIndex).toString() + " yd",
                    Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
            }
        }

        dc.setColor(MUTED, BG);
        dc.drawText(cx, h * 91 / 100, Graphics.FONT_XTINY, "SELECT: NEXT CLUB",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
