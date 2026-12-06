import Toybox.Graphics;
import Toybox.WatchUi;

class HCI_TrackShotView extends WatchUi.View {

    const BG    = 0x0B0C0A;
    const LIME  = 0xCCFF66;
    const HALO  = 0x1F2A10;
    const MUTED = 0x8A8C86;

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var cy = h * 51 / 100;
        var outerR = h * 21 / 100;
        var innerR = h * 17 / 100;

        dc.setColor(BG, BG);
        dc.clear();

        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 17 / 100, Graphics.FONT_XTINY, getApp().selectedClubName().toUpper(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(HALO, BG);
        dc.fillCircle(cx, cy, outerR);
        dc.setColor(LIME, BG);
        dc.fillCircle(cx, cy, innerR);

        dc.setColor(BG, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy, Graphics.FONT_MEDIUM, "HIT",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        var gpsStatus = "WAITING FOR GPS";
        if (getApp().gpsLat != null) { gpsStatus = "GPS READY"; }
        if (getApp().isDemo) { gpsStatus = "DEMO"; }
        dc.drawText(cx, h * 79 / 100, Graphics.FONT_XTINY, gpsStatus,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(cx, h * 86 / 100, Graphics.FONT_XTINY, getApp().motionStatusText(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
