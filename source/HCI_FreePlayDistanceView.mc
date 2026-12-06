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

        dc.setColor(MUTED, BG);
        dc.drawText(cx, h * 31 / 100, Graphics.FONT_XTINY, "SHOT DISTANCE",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(WHITE, BG);
        dc.drawText(cx, h * 49 / 100, Graphics.FONT_NUMBER_MEDIUM, app.shotYardsValueText(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(LIME, BG);
        dc.drawText(cx, h * 67 / 100, Graphics.FONT_XTINY, "YARDS",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
