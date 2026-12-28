<div align="center">

# AirDice

### Your AirPods. A physical dice controller.

A native iPhone app that turns a shake of your AirPods into a fair dice roll.

![Platform: iOS 17+](https://img.shields.io/badge/iOS-17%2B-193B34?style=flat-square&logo=apple&logoColor=white)
![Built with SwiftUI](https://img.shields.io/badge/Built_with-SwiftUI-F05138?style=flat-square&logo=swift&logoColor=white)
![No external dependencies](https://img.shields.io/badge/Dependencies-None-193B34?style=flat-square)

[Get started](#get-started) · [Hardware limitations](#hardware-limitations) · [Development](#development)

</div>

<br>

<div align="center">
<img src="docs/screenshots/waiting.png" width="240" alt="AirDice's pine tabletop and ivory die, waiting for AirPods">
&nbsp;&nbsp;
<img src="docs/screenshots/simulated-roll.png" width="240" alt="A clearly labeled simulated roll with recent history">
&nbsp;&nbsp;
<img src="docs/screenshots/setup.png" width="240" alt="Native AirPods setup instructions and hardware compatibility notice">
</div>

<p align="center"><sub>Actual iPhone Simulator captures. The shown result is simulated, not evidence of live AirPods input.</sub></p>

## A dice tray for your game table

Hold compatible AirPods **outside your ears**, shake them in your hand, and let
them settle. AirDice listens for headphone motion and reveals a number from
**1 to 6** on a quiet, shared tabletop screen.

- **Real headphone input** — `CMHeadphoneMotionManager`, never the iPhone accelerometer.
- **Shake → settle → reveal** — a finite-state detector with hysteresis and cooldown.
- **Fair outcomes** — motion decides *when* to roll; `Int.random(in: 1...6)` decides the face.
- **A focused native stage** — matte ivory die, pine tabletop, and the last five rolls.
- **Diagnostics on demand** — live sensor readings, sample age/rate, experimental thresholds, and a bounded event log.
- **Honest manual testing** — a labeled **Simulate Roll** action inside Sensor Debug.
- **Local by design** — no backend, accounts, subscriptions, or external dependencies.

> [!IMPORTANT]
> **Out-of-ear motion streaming is hardware- and firmware-dependent.**
> Disabling Automatic Ear Detection does not guarantee samples. The app must
> receive recent real readings before showing readiness. End-to-end AirPods
> behavior still needs validation on physical hardware; Simulator tests cannot
> establish compatibility.

## Get started

### Requirements

- A Mac with Xcode and the iOS SDK.
- An iPhone running **iOS 17 or later** for real sensor testing.
- Compatible AirPods exposing headphone motion through Core Motion.
- An Apple Account configured in Xcode for device signing. A free account can be
  used for personal development installs; paid membership is not needed for this.

### Build and run

```sh
git clone https://github.com/adityatheperson/airdice.git
cd airdice
open AirDice.xcodeproj
```

1. Select the **AirDice** scheme.
2. For a physical iPhone, choose your own team under **Signing & Capabilities**.
3. Select a run destination and press **⌘R**.
4. If prompted, enable Developer Mode and trust the developer profile on the phone.

### Set up the AirPods

1. Connect compatible AirPods to the iPhone.
2. Open **Settings → Bluetooth → ⓘ beside your AirPods**.
3. Turn **Automatic Ear Detection off**, where available.
4. Hold the AirPods **outside your ears** and return to AirDice.
5. Wait for **Ready to roll**, then shake gently and let them come to rest.

Use a secure grip and a soft surface. Do not throw or drop your AirPods.

The question-mark button opens setup instructions. The sliders button opens
**Sensor Debug**, including the manual test action.

## Hardware limitations

- Bluetooth audio connectivity is **not** proof of motion-data access.
- Some AirPods/firmware combinations stop streaming outside the ears regardless
  of the Automatic Ear Detection setting.
- If samples are missing, stale, or unavailable, AirDice reports that state
  rather than substituting phone motion or inventing sensor readings.
- Only motion privacy access is requested (`NSMotionUsageDescription`); no
  microphone, camera, or location permission is needed.
- The iOS Simulator supports UI testing and manual simulation, **not live AirPods motion**.

## Development

### Build and test from the terminal

First discover available destinations:

```sh
xcrun simctl list devices available
xcodebuild -project AirDice.xcodeproj -scheme AirDice -showdestinations
```

Replace the example destination with an installed simulator:

```sh
xcodebuild -project AirDice.xcodeproj -scheme AirDice \
  -configuration Debug \
  -destination 'platform=iOS Simulator,name=iPhone 17' build

xcodebuild -project AirDice.xcodeproj -scheme AirDice \
  -configuration Debug \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

The latest local verification passed **16 unit tests** on an iPhone 18 Pro
simulator. Tests cover motion magnitudes, noise rejection, settling interruption,
single-result behavior, cooldown, disconnection, result range, and view-model
coordination. They do not certify real AirPods compatibility.

### Detector defaults

| Parameter | Initial value |
| --- | --- |
| Rotation start / stop | 2.0 / 0.5 rad/s |
| Acceleration start / stop | 1.5 / 0.5 g |
| Minimum active rolling | 200 ms |
| Settling | 500 ms |
| Cooldown | 1 second |

These are **experimental, not calibrated** values. Adjust them in Sensor Debug.
The detector is independent of Core Motion and can be tested with synthetic
samples without pretending hardware is connected.

### Project layout

```text
AirDice/
├── AirDiceApp.swift
├── Models/              Motion samples, states, and results
├── Services/            Headphone motion lifecycle and readings
├── Logic/               Testable roll-detection state machine
├── ViewModels/          Observable state and dice coordination
└── Views/               Native stage, die, setup, and diagnostics
AirDiceTests/            XCTest algorithm and view-model coverage
docs/screenshots/        Simulator screenshots used in this README
```

### Design and review

- [DESIGN.md](DESIGN.md) — implemented visual tokens, layout, motion, and accessibility.
- [PRODUCT.md](PRODUCT.md) — product intent and constraints.
- [AGENTS.md](AGENTS.md) — guidance for coding agents.
- [UI plan](.impeccable/ui-plan.md) — Astra's planning handoff to Sol.
- [UI review](.impeccable/review/finish-review.md) — scoped review and remaining validation limits.

Debug builds accept `-review-setup`, `-review-debug`, and `-review-simulate`
launch arguments for repeatable screen capture. Simulation uses the real manual
test action, not fixed outcomes or fabricated sensor input.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Bug reports are especially useful when
they include the iPhone model, iOS version, AirPods model/firmware, out-of-ear
behavior, and a Sensor Debug screenshot.
