import Toybox.Graphics;
import Toybox.WatchUi;

class HCI_ModeSelectView extends WatchUi.View {

    const BG = 0x0B0C0A;
    const LIME = 0xCCFF66;
    const WHITE = 0xF2F2F0;

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var app = getApp();

        dc.setColor(BG, BG);
        dc.clear();

        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 22 / 100, Graphics.FONT_XTINY, "HCI Golf App :)",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        for (var i = 0; i < app.MODE_COUNT; i++) {
            var label = app.modeNameAt(i);
            var y = h * (42 + i * 18) / 100;
            if (i == app.selectedModeIndex) {
                var rowW = dc.getTextWidthInPixels(label, Graphics.FONT_XTINY) + w * 12 / 100;
                var rowH = h * 12 / 100;
                dc.setColor(LIME, BG);
                dc.fillRoundedRectangle(cx - rowW / 2, y - rowH / 2, rowW, rowH, rowH / 2);
                dc.setColor(BG, Graphics.COLOR_TRANSPARENT);
            } else {
                dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
            }
            dc.drawText(cx, y, Graphics.FONT_XTINY, label,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }
}
