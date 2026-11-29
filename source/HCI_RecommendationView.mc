import Toybox.Graphics;
import Toybox.WatchUi;

class HCI_RecommendationView extends WatchUi.View {

    const BG    = 0x0B0C0A;
    const LIME  = 0xCCFF66;
    const WHITE = 0xF2F2F0;
    const MUTED = 0x8A8C86;

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;

        dc.setColor(BG, BG);
        dc.clear();

        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 22 / 100, Graphics.FONT_XTINY, "RECOMMENDED",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(cx, h * 34 / 100, Graphics.FONT_XTINY, "USE",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 47 / 100, Graphics.FONT_MEDIUM, "7 Iron",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 58 / 100, Graphics.FONT_XTINY, "PLAYS LIKE 145 YD",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var btnW = w * 62 / 100;
        var btnH = h * 13 / 100;
        var btnX = cx - btnW / 2;
        var btnY = h * 70 / 100;
        var midY = btnY + btnH / 2;

        dc.setColor(LIME, BG);
        dc.fillRoundedRectangle(btnX, btnY, btnW, btnH, btnH / 2);

        dc.setColor(BG, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, midY, Graphics.FONT_XTINY, "SELECT  >",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
