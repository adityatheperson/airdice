# AirDice — AirPods-Powered Dice Rolling

A native iOS app (SwiftUI, iOS 17+) that turns your Apple AirPods into a physical
dice-rolling controller. Hold the AirPods in your hand, shake/roll them, and the
app detects the motion via `CMHeadphoneMotionManager` and reveals a random die
face (1–6).

Motion determines **when** a roll happens. `Int.random(in: 1...6)` determines the
value — every face has equal probability. Outcomes are never derived from
orientation.

## Project layout

```
AirDice.xcodeproj
AirDice/
  AirDiceApp.swift                 App entry point
  Models/
    MotionSample.swift             Sensor reading (decoupled from CoreMotion)
    RollState.swift                MotionStatus + RollState enums
    RollResult.swift               Completed roll (value, timestamp, simulated flag)
  Logic/
    RollDetector.swift             IDLE → ROLLING → SETTLING → (cooldown) → IDLE
  Services/
    HeadphoneMotionService.swift   CMHeadphoneMotionManager wrapper (@MainActor)
  ViewModels/
    DiceViewModel.swift            Observable state, history, event log
  Views/
    ContentView.swift              Main dice interface (dark theme)
    DiceView.swift                 Graphical pip die + rolling animation
    DebugView.swift                Live sensors, thresholds, bounded event log
AirDiceTests/
  RollDetectorTests.swift          11 detector tests (requirements 1–10 + spike)
  MotionMathTests.swift            Magnitude math, hysteresis, ViewModel wiring
```

Sensor reading (`HeadphoneMotionService`) is separated from roll detection
(`RollDetector`), so the algorithm is fully testable with simulated samples.

## Roll-detection algorithm

Finite-state machine with threshold hysteresis:

- **IDLE** — below thresholds, monitoring.
- **ROLLING** — entered when rotation magnitude ≥ 2.0 rad/s **or** acceleration
  magnitude ≥ 1.5 g. A brief spike alone is not enough: sustained active motion
  of ≥ 200 ms is required before settling can begin, otherwise prolonged quiet
  discards it as noise (back to IDLE, no result).
- **SETTLING** — entered when motion drops below the stop thresholds
  (0.5 rad/s and 0.5 g). If strong motion resumes, returns to ROLLING
  (settling timer cancelled). Values in the hysteresis band hold the state
  without restarting the timer.
- **RESULT + cooldown** — after ~500 ms of quiet, exactly one `Int.random`
  result is emitted, then a 1 s cooldown suppresses duplicates.

All thresholds live in `RollDetectorConfig` and are adjustable at runtime from
the Sensor Debug screen (gear icon) — they are experimental and **not
calibrated** for actual AirPods hardware.

## Setup: testing on a real iPhone

1. Open `AirDice.xcodeproj` in Xcode on a Mac with your Apple ID signed in.
2. Select your **physical iPhone** (iOS 17+) as the run destination.
   AirPods motion APIs do not work in the Simulator.
3. Set the app target's Signing team to your Apple ID, then Run.
4. Connect supported AirPods (Pro / Pro 2 / Max with motion sensors).
5. On iPhone go to **Settings → Bluetooth → ⓘ (your AirPods) → turn OFF
   Automatic Ear Detection** (in-app setup sheet says the same).
6. Take the AirPods **out of your ears**, hold them, return to the app.
7. The status should read **“Ready to Roll”** with a green **live** indicator.
   Shake the AirPods to roll.

## Known hardware limitations (important)

- **Out-of-ears streaming is hardware/firmware-dependent and cannot be
  guaranteed from code.** Some AirPods models stop delivering
  `CMHeadphoneMotionManager` samples when removed from ears, regardless of the
  Automatic Ear Detection setting. The app verifies samples are actually
  arriving (live indicator + sample age on the debug screen) and reports
  “Waiting for AirPods” / “Motion Unavailable” explicitly instead of faking
  data. If your model stops streaming out of ears, that combination is
  unsupported — the app will say so.
- An active Bluetooth audio connection does **not** imply motion-data access.
- Microphone, camera, location, etc. are never requested — only
  `NSMotionUsageDescription`.

## Manual test mode

The **Simulate Roll** button generates a random result with the same animation
for UI testing without AirPods. Simulated rolls are tagged `[SIM]` in the event
log, get a yellow outline in history, and never change the motion status —
simulation is never presented as connected hardware.

## Build & test

```bash
# Build (physical device or simulator)
xcodebuild -project AirDice.xcodeproj -scheme AirDice \
  -destination 'platform=iOS Simulator,name=iPhone 17' build

# Run the 16 unit tests (no hardware needed)
xcodebuild -project AirDice.xcodeproj -scheme AirDice \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

## Definition-of-Done status

- [x] Builds and runs (verified on simulator; device run needs a physical iPhone).
- [x] Streams live AirPods motion via `CMHeadphoneMotionManager` (code path;
      live hardware verification requires device + supported AirPods).
- [ ] Out-of-ears continuity — **must be verified on hardware**; the app
      detects and reports either outcome honestly.
- [x] Shake → exactly one random 1–6 result; repeatable without touching iPhone.
- [x] Disconnect/permission errors handled; debug screen shows live readings.
- [x] Clean dark UI; 16/16 unit tests passing.
