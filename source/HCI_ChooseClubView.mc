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

        var rowH = h * 9 / 100;
        var rowW = w * 60 / 100;
        var rowX = cx - rowW / 2;
        var startY = h * 42 / 100;
        var app = getApp();

        // Text inset inside the pill, from both ends
        var textLeft  = rowX + rowW * 14 / 100;
        var textRight = rowX + rowW * 86 / 100;

        dc.setColor(BG, BG);
        dc.clear();

        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 15 / 100, Graphics.FONT_XTINY, "CHOOSE CLUB",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var rec = app.recommendedClubText();
        if (rec.length() > 0) {
            dc.setColor(LIME, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, h * 27 / 100, Graphics.FONT_XTINY, rec,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }

        for (var i = 0; i < app.clubCount(); i++) {
            var y = startY + i * rowH;

            if (i == app.selectedClubIndex) {
                dc.setColor(LIME, BG);
                dc.fillRoundedRectangle(rowX, y - rowH / 2, rowW, rowH, rowH / 2);
                dc.setColor(BG, Graphics.COLOR_TRANSPARENT);
            } else {
                dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
            }

            dc.drawText(textLeft, y, Graphics.FONT_XTINY, app.clubNameAt(i),
                Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(textRight, y, Graphics.FONT_XTINY, app.CLUB_CARRY[i].toString(),
                Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }
}