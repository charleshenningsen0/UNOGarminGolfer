import Toybox.Graphics;
import Toybox.WatchUi;

class HCI_ChooseClubView extends WatchUi.View {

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
        var rowH = h * 12 / 100;
        var rowW = w * 62 / 100;
        var rowX = cx - rowW / 2;
        var clubs = ["Driver", "3 Wood", "5 Iron", "7 Iron", "Wedge"];
        var yards = ["245 yd", "220 yd", "178 yd", "154 yd", "95 yd"];
        var startY = h * 39 / 100;
        var selected = 3;

        dc.setColor(BG, BG);
        dc.clear();

        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 16 / 100, Graphics.FONT_XTINY, "CHOOSE CLUB",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        for (var i = 0; i < clubs.size(); i++) {
            var y = startY + i * rowH;
            if (i == selected) {
                dc.setColor(LIME, BG);
                dc.fillRoundedRectangle(rowX, y - rowH / 2, rowW, rowH, rowH / 2);
                dc.setColor(BG, Graphics.COLOR_TRANSPARENT);
            } else {
                dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
            }

            dc.drawText(rowX + rowW * 10 / 100, y, Graphics.FONT_XTINY, clubs[i],
                Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(rowX + rowW * 90 / 100, y, Graphics.FONT_XTINY, yards[i],
                Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }
}
