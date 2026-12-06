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
        var rowH = h * 10 / 100;
        var rowW = w * 70 / 100;
        var rowX = cx - rowW / 2;
        var startY = h * 46 / 100;
        var app = getApp();

        dc.setColor(BG, BG);
        dc.clear();

        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 12 / 100, Graphics.FONT_XTINY, "CHOOSE CLUB",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var rec = app.recommendedClubText();
        if (rec.length() > 0) {
            dc.setColor(LIME, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, h * 21 / 100, Graphics.FONT_XTINY, rec,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }

        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 31 / 100, Graphics.FONT_XTINY, app.motionStatusText(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        for (var i = 0; i < app.clubCount(); i++) {
            var y = startY + i * rowH;
            if (i == app.selectedClubIndex) {
                dc.setColor(LIME, BG);
                dc.fillRoundedRectangle(rowX, y - rowH / 2, rowW, rowH, rowH / 2);
                dc.setColor(BG, Graphics.COLOR_TRANSPARENT);
            } else {
                dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
            }

            dc.drawText(rowX + rowW * 8 / 100, y, Graphics.FONT_XTINY, app.clubNameAt(i),
                Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(rowX + rowW * 92 / 100, y, Graphics.FONT_XTINY, app.clubYardsAt(i),
                Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }
}