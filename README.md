# HCI-GOLF

A golf assistant for Garmin watches. Choose Elmwood Park (hole-by-hole round) or Free Play. Each shot's distance is measured from GPS, and Elmwood mode uses mapped course data for the distance to the green.

Current target: **Forerunner 165 (fr165)**, Connect IQ API 5.2.0.

## Features

- **Mode selection:** choose Elmwood Course or Free Play with UP/DOWN and SELECT.
- **Start screen (Elmwood):** shows the current hole, par, and yardage from the scorecard for holes 1 to 5. UP and DOWN change the hole.
- **Locate ball:** SELECT saves your GPS position as the ball for that hole.
- **Distance screen (Elmwood):** shows yards from the saved ball to the mapped green center. SELECT opens club selection.
- **Choose club:** the recommended club is preselected based on the distance to the green. UP/DOWN change the club. Each row shows the club's carry distance.
- **Hit:** shows the selected club and GPS status. SELECT records the shot start and opens the locate screen.
- **Shot tracking:** after a hit, locating the ball records the shot length and returns to the distance screen.
- **Free Play:** after a hit, the locate screen measures the shot and the distance screen shows its length. SELECT or BACK returns to club selection for the next shot.
- **Saved positions:** each hole's ball position is stored on the watch and kept after the app closes.
- **Motion controls:** raise, hold, and lower your arm to advance. On Choose Club, tilt left or right to scroll. Buttons always work as well.

## Recommendation

The recommendation uses carry distance. It picks the shortest club whose carry reaches the yards to the green center. If no club reaches it, the Driver is used.

| Club | Carry (yd) | Total (yd) |
|---|---|---|
| Driver | 190 | 208 |
| 3-Wood | 170 | 185 |
| 5-Iron | 133 | 143 |
| 7-Iron | 118 | 125 |
| Wedge | 88 | 93 |

The choose-club screen shows carry only. The total is kept in the app data for later use.

## Screen Flow

```
Mode select
  +-- ELMWOOD COURSE
  |     Start (UP/DOWN hole) --SELECT--> Locate ball --SELECT--> Distance
  |                                                                |  SELECT
  |                                                                v
  |     Choose club (recommended preselected) --SELECT--> Hit --SELECT--> Locate ball
  |                                                                |
  |                                                                +--SELECT--> Distance (repeat)
  |
  +-- FREE PLAY
        Choose club --SELECT--> Hit --SELECT--> Locate ball --SELECT--> Distance
             ^                                                              |
             +----------------------- SELECT or BACK ----------------------+
```

| Button | Mode select | Start | Locate ball | Distance | Choose club | Hit |
|---|---|---|---|---|---|---|
| UP / DOWN | Change mode | Change hole | - | - | Change club | - |
| SELECT | Open mode | Locate ball | Save ball | Club select (Elmwood) / Club select (Free Play) | Open Hit | Record start, open Locate |
| BACK | Exit app | Mode select | Previous screen | Start (Elmwood) | Distance (Elmwood) / Mode select (Free Play) | Club select |

## Project Structure

```
HCI-GOLF/
├── manifest.xml                  App ID, product (fr165), permissions
├── monkey.jungle                 Build configuration
├── resources/
│   ├── resources.xml             Declares the hole01-hole05 JSON resources
│   ├── jsonData/                 One compact course file per hole
│   │   ├── hole01.json
│   │   └── ...
│   ├── drawables/
│   ├── layouts/
│   ├── menus/
│   └── strings/
└── source/
    ├── HCI-GOLFApp.mc            App class: GPS, motion, holes, club table, shots, saved balls
    ├── HCI-StartDelegate.mc      Button handling for every screen
    ├── HCI_ModeSelectView.mc     Mode selection screen
    ├── HCI_StartHoleView.mc      Start screen
    ├── HCI_LocateBallView.mc     Locate ball screen
    ├── HCI_DistanceView.mc       Distance screen (Elmwood)
    ├── HCI_ChooseClubView.mc     Club selection screen
    ├── HCI_TrackShotView.mc      Hit screen
    ├── HCI_FreePlayDistanceView.mc  Shot length screen (Free Play)
    ├── HCI_RecommendationView.mc Recommendation design, not in the active flow
    └── GolfGeo.mc                Distance and geometry calculations
```

## Course Data

Each hole file in `resources/jsonData/` contains only the features the app uses: tee, green, bunker, water, hazard, and the primary playing line. Paths, pins, and fairways were removed to keep the files small. Coordinates are rounded to 6 decimals (about 0.1 m).

Holes 1 to 5 are included. Holes 6 to 18 have no data yet.

Par and yardage come from the scorecard in `HCI-GOLFApp.mc`. The app shows the scorecard yardage when it's available. If not, it shows an estimate from the mapped playing line, marked with `~`.

## Distance Calculations

`GolfGeo.analyze` measures from the saved ball position to the mapped green:

- **Center:** the mapped green center. This is the number shown on the distance screen and used for club recommendation.
- **Front and back:** estimated along the tee-to-green axis. Calculated, not yet shown on screen.
- **Water carry:** calculated, not yet shown.

Distances are straight-line estimates from mapped geometry. They are not the daily pin position, and they don't account for elevation or wind.

## Setup and Build

Start the simulator connection first, then compile and run.

**1. Start the simulator connection**
```powershell
& "C:\Users\Eduardo\AppData\Roaming\Garmin\ConnectIQ\Sdks\connectiq-sdk-win-9.2.0-2026-06-09-92a1605b2\bin\connectiq.bat"
```

**2. Compile**
```powershell
java -Xms1g -jar "C:\Users\Eduardo\AppData\Roaming\Garmin\ConnectIQ\Sdks\connectiq-sdk-win-9.2.0-2026-06-09-92a1605b2\bin\monkeybrains.jar" -o bin\HCIGOLF.prg -f monkey.jungle -y "C:\Users\Eduardo\OneDrive - University of Nebraska\Fall 2026\CSCI 4250\developer_key" -d fr165 -w
```

**3. Run in the simulator**
```powershell
& "C:\Users\Eduardo\AppData\Roaming\Garmin\ConnectIQ\Sdks\connectiq-sdk-win-9.2.0-2026-06-09-92a1605b2\bin\monkeydo.bat" "bin\HCIGOLF.prg" fr165
```

Keep the developer key private and don't commit it to version control.

## Testing in the Simulator

1. Build and run on fr165.
2. **Mode select:** UP/DOWN to pick Elmwood Course, then SELECT.
3. **Start:** confirm `HOLE 1` and its par and yardage. UP/DOWN changes holes. SELECT opens Locate.
4. **Locate:** set a simulator position near the hole 1 tee and press SELECT. The distance screen should show a number.
5. **Distance:** SELECT opens Choose Club with the recommended club highlighted.
6. **Choose club:** UP/DOWN to change the club, then SELECT to open Hit.
7. **Hit:** wait for GPS READY, then SELECT to record the start and open Locate.
8. **Locate:** move the simulator position about 50 yards and press SELECT. The distance screen shows the new yardage to the green.
9. **Distance:** BACK returns to Start.
10. **Free Play:** from mode select, choose Free Play, then run Club → Hit → Locate → Distance. Confirm the shot length appears and that SELECT or BACK returns to club selection.

On a physical FR165, keep your wrist still in its normal lowered position for about one second after launching the app so motion controls can calibrate. On Choose Club, tilt left or right and return to neutral between tilts. On other screens, raise your arm, hold it briefly, then lower it with a quick, distinct movement. Use the buttons if motion input is unavailable or needs tuning.

## Known Limitations

- Wind is not shown because the watch has no wind data.
- Motion gestures need testing on a physical FR165. The simulator may not provide realistic wrist motion. Thresholds are not yet tuned.
- Motion calibration uses the first second of sensor samples after startup. Keep your wrist still during it.
- Shots are kept in memory only. They are lost when the app closes.
- The Elmwood distance screen doesn't show the last shot length yet.
- Holes 6 to 18 have no data.
- Only tested in the simulator so far.

## Planned Features

- Front and back yardages on the distance screen
- Hole-end summary when the ball is on or near the green (distance of 0 or 1 yard)
- Saved shot history (club, start and end positions, distance)
- Round summary

## Data Sources

- Course geometry: OpenStreetMap, cleaned and exported per hole.
- Par, yardage, and stroke index: Elmwood Park scorecard (holes 1 to 5).