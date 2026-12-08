# HCI-GOLF

A golf assistant for Garmin watches. Choose an Elmwood Park hole-by-hole round or free play, where each shot's GPS distance is measured without requiring course data.

Current target: **Forerunner 165 (fr165)**, Connect IQ API 5.2.0.

## Features

- **Mode selection:** choose Elmwood Park or Free Play with UP/DOWN and SELECT.
- **Start screen:** in Elmwood mode, shows the current hole, par, and yardage from the scorecard for holes 1 to 5. UP and DOWN change the hole.
- **Motion controls:** keep your wrist still briefly when the app opens to calibrate. On Choose Club, tilt left/right to scroll. On other screens, raise your arm and hold it for about 0.7 seconds, then make a quick downward movement to continue. Buttons remain available.
- **Choose club:** tilt left/right or use UP/DOWN to select a club; the advance gesture or SELECT continues to shot tracking.
- **Track shot:** shows GPS readiness and the selected club. Use the advance gesture or press SELECT at impact to record the shot's GPS start position.
- **Locate ball:** use the advance gesture or press SELECT at the ball to save its GPS position. Elmwood mode saves it for the current hole; Free Play uses it to calculate the shot distance without changing course data.
- **Distance screen:** Elmwood mode shows the yardage from the saved ball to the mapped green center and the recorded shot length. Free Play shows the measured shot distance. The advance gesture or SELECT goes to the next hole or club selection, respectively.
- **Saved positions:** each hole's ball position is stored on the watch and kept after the app closes.

## Screen Flow

```
Mode selection --Elmwood--> Hole start --SELECT--> Choose club --SELECT--> Track shot
                         |                                                  --SELECT at impact--> Locate ball
                         |                                                                       --SELECT--> Distance
                         |                                                                       --SELECT: next hole--> Hole start
                         |
                         +--Free Play--> Choose club --SELECT--> Track shot --> Locate ball --> Distance
                                                                                  ^              |
                                                                                  +--repeat shot-+
```

| Button | Mode selection | Hole start | Choose club | Track shot | Locate ball | Distance |
|---|---|---|---|---|---|---|
| UP / DOWN | Choose mode | Change hole | Change club | - | - | - |
| SELECT | Start selected mode | Open club selection | Continue | Record shot GPS | Save ball GPS | Next hole or club |
| BACK | Exit app | Return to mode selection | Return to previous screen | Return to mode or hole start | Return to mode or hole start | Return to mode or hole start |

## Project Structure

```
HCI-GOLF/
├── manifest.xml              App ID, product (fr165), permissions
├── monkey.jungle             Build configuration
├── resources/
│   ├── resources.xml         Declares the hole01-hole05 JSON resources
│   ├── jsonData/             One compact course file per hole
│   │   ├── hole01.json
│   │   └── ...
│   ├── drawables/
│   ├── layouts/
│   ├── menus/
│   └── strings/
└── source/
    ├── HCI-GOLFApp.mc        App class: GPS, holes, saved balls, scorecard data
    ├── HCI-StartDelegate.mc   Button handling for the start, locate, and distance screens
    ├── HCI_ModeSelectView.mc Mode selection screen
    ├── HCI_StartHoleView.mc  Start screen
    ├── HCI_ChooseClubView.mc Club selection screen
    ├── HCI_TrackShotView.mc  Shot tracking screen
    ├── HCI_LocateBallView.mc Locate screen
    ├── HCI_DistanceView.mc   Distance and shot length screen
    ├── HCI_RecommendationView.mc Recommendation screen design (not in active flow)
    └── GolfGeo.mc           Distance and geometry calculations
```

## Course Data

Each hole file in `resources/jsonData/` contains only the features the app uses: tee, green, bunker, water, hazard, and the primary playing line. Paths, pins, and fairways were removed to keep the files small. Coordinates are rounded to 6 decimals (about 0.1 m).

Holes 1 to 5 are included. Holes 6 to 18 have no data yet.

Par and yardage come from the scorecard in `HCI-GOLFApp.mc`. The app shows the scorecard yardage when it's available. If not, it shows an estimate from the mapped playing line, marked with `~`.

## Distance Calculations

`GolfGeo.analyze` measures from the saved ball position to the mapped green:

- **Center:** the mapped green center. This is the number shown on the distance screen.
- **Front and back:** estimated along the tee-to-green axis. Calculated, not yet shown on screen.
- **Water carry:** available in the result, not yet shown.

Distances are straight-line estimates from mapped geometry. They are not the daily pin position, and they don't account for elevation or wind.

## Testing in the Simulator

1. Build and run the `HCI-GOLF` target on fr165.
2. On mode selection, use UP/DOWN to choose Elmwood Course or Free Play, then SELECT.
3. In Elmwood mode, confirm `HOLE 1` and its par/yardage appear. UP/DOWN changes holes; SELECT opens club selection.
4. In either mode, choose a club with UP/DOWN and press SELECT. Wait for GPS READY on Track Shot, then press SELECT at the shot location.
5. Move the simulator position to the ball and press SELECT on Locate Ball.
6. Elmwood mode shows distance to the mapped green and the shot length; SELECT advances to the next hole.
7. Free Play shows the measured shot length; SELECT returns to club selection for another shot. Verify repeating this does not change saved Elmwood ball positions.

On a physical FR165, keep your wrist still in its normal lowered position for about one second after launching the app so motion controls can calibrate. On Choose Club, tilt left/right and return to neutral between tilts. On other screens, raise your arm, hold it up briefly, then lower it with a distinct quick movement. Keep using the buttons if motion input is unavailable or needs tuning.

## Known Limitations

- Wind is shown as `-- mph` because the watch has no wind data.
- Motion gestures require accelerometer samples and are intended to be tuned on a physical FR165; the simulator may not provide realistic wrist-motion data.
- Motion calibration uses the first second of sensor samples after app startup. Keep your wrist still in its normal, lowered position during this brief calibration.
- GPS coordinates and shot distance are not saved as a per-shot history.
- Re-locating a ball is only possible by starting that hole's flow again.
- Holes 6 to 18 have no data.
- Only tested in the simulator so far.

## Planned Features

- Front and back yardages on the distance screen
- Club recommendation based on distance
- Persisting a history of shots (club, start and end positions, distance)
- Round summary

## Data Sources

- Course geometry: OpenStreetMap, cleaned and exported per hole.
- Par, yardage, and stroke index: Elmwood Park scorecard (holes 1 to 5).

## Project Milestones

Milestones use the dates below as inclusive endpoints. Each milestone covers commits since the previous milestone. Commit counts and summaries are based on the project's `main` branch history.

### M1 — October 22 (3 commits)

- Prototyped golf-distance calculations in Python and documented the distance project.
- Tested the watch interface with fake data.

### M2 — November 3 (0 commits)

- No commits were recorded in this period.

### M3 — November 17 (8 commits)

- Selected the Forerunner 165 target and added GPS permission.
- Cleaned and organized hole data, removed generated compilation files, and updated Git ignore configuration.
- Added screen navigation, renamed project files, and translated the Python distance calculations into Monkey C with additional functionality.
- Updated the project README.

### M4 — December 8 (17 commits)

- Completed additional screens and introduced Free Play.
- Added motion controls while keeping button navigation available.
- Restored project files, fixed bugs, and made readability and gesture-flow improvements.
- Added a demo for multiple holes, a summary page, and Garmin upload instructions.


## Build and Run

Install the Garmin Connect IQ SDK and add its `bin` directory to your `PATH` so the `monkeyc` and `monkeydo` commands are available. SDK installation paths vary by computer and operating system. Generate a developer key and replace `path/to/developer_key.der` below with its location. Keep the key private and do not commit it to the repository.

Build the app:

```sh
monkeyc -d fr165 -f monkey.jungle -o bin/HCIGOLF.prg -y path/to/developer_key.der -w
```

Run the app in the fr165 simulator:

```sh
monkeydo bin/HCIGOLF.prg fr165
```

To build a release package from the command line, add `-r` to the `monkeyc` command. Alternatively, in VS Code use **Monkey C: Generate a Developer Key** and **Monkey C: Build for Device** from the Command Palette.

To install on a physical Garmin, connect the watch to your computer and copy the generated `.prg` file into the watch's `GARMIN/APPS` folder. On macOS, a tool such as OpenMTP may be used for file transfer.