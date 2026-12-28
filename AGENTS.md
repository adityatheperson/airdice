# AirDice — Agent Guide

## Scope and product

These instructions apply throughout this repository. Read `PRODUCT.md` for product intent and `README.md` for setup and hardware testing.

AirDice is a native iOS 17+ SwiftUI app written in Swift using MVVM. Compatible AirPods held **outside the ears** act as the physical dice controller. Keep the app dependency-free: no backend, database, accounts, subscriptions, or web-app replacement.

## Non-negotiable behavior

- Use `CMHeadphoneMotionManager` for real input. Never substitute iPhone motion, undocumented Bluetooth access, or fabricated sensor samples.
- A Bluetooth audio connection or `isDeviceMotionAvailable` alone is not proof of streaming. Verify actual, recent samples before presenting a live/ready state.
- Explain that users should disable Automatic Ear Detection. This is a setup step, **not a guarantee** of out-of-ear streaming; support depends on hardware and firmware.
- Motion decides **when** to roll, never the outcome. Generate results with `Int.random(in: 1...6)`, not orientation.
- Produce at most one result per physical roll. Preserve hysteresis, sustained-motion filtering, settling, and cooldown. Interruptions must cancel incomplete rolls without producing results.
- Thresholds are experimental and adjustable, not hardware-calibrated claims.
- Keep simulation explicitly labeled in UI/history/logs. Simulation must never imply that AirPods are connected or streaming.
- Request only motion privacy access (`NSMotionUsageDescription`); no unrelated permissions.

## Code map and conventions

| Path | Responsibility |
| --- | --- |
| `AirDice/AirDiceApp.swift` | App entry point |
| `AirDice/Services/HeadphoneMotionService.swift` | Core Motion lifecycle, samples, availability, errors |
| `AirDice/Logic/RollDetector.swift` | Hardware-independent finite-state machine and configuration |
| `AirDice/ViewModels/DiceViewModel.swift` | Observable state, detector coordination, generation, history, bounded logs |
| `AirDice/Models/` | Motion samples, states, results |
| `AirDice/Views/` | Main screen, die rendering/animation, debug and setup UI |
| `AirDiceTests/` | XCTest detector, math, and view-model tests |
| `AirDice.xcodeproj/project.pbxproj` | Targets, file membership, signing and privacy build settings |

- Preserve the separation between sensor acquisition and detection; tests must feed simulated samples without hardware.
- Keep UI and service coordination main-actor isolated. Convert callbacks into value samples and serialize state changes.
- Keep timestamps consistent within a detector session; use explicit time in tests rather than wall-clock sleeps.
- Bound logs and history. Cancel background work when its owner or activity ends.
- Animations must stop when rolling ends, including discarded spikes and disconnections. Prefer cancellable tasks or finite animation steps over persistent `repeatForever` transactions. Honor Reduce Motion.
- Match existing Swift style and avoid unrelated refactors. Add new files to the appropriate Xcode target.

## Build and test

Discover available destinations instead of assuming a specific simulator or attached phone:

```sh
xcodebuild -list -project AirDice.xcodeproj
xcrun simctl list devices available
xcrun devicectl list devices
```

Example simulator build and tests (replace the destination if needed):

```sh
xcodebuild -project AirDice.xcodeproj -scheme AirDice \
  -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 17' build
xcodebuild -project AirDice.xcodeproj -scheme AirDice \
  -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 17' test
```

Run tests after logic changes; build after SwiftUI changes. Cover stationary/sub-threshold input, sustained motion, exactly one completion, continuous motion, interrupted settling, cooldown, subsequent rolls, disconnection, and result range. Add regression tests for fixed bugs. Report the tests actually run, not historical counts.

Simulator testing covers UI, simulation, and algorithm tests, **not real AirPods motion**. Physical validation must confirm fresh sample age/rate with AirPods outside ears, shake/settle detection, repeated rolls, and interruption handling. Never claim hardware validation from a successful build or unit tests.

## Design workflow

- The user requested **professional redesign mockups**, not another unapproved polish of the current design. Do not treat the incumbent UI as the approved final visual direction.
- Confirmed scene: tabletop/board-game use. Confirmed home-screen goal: a pure consumer stage with die, subtle connection status, and recent history; developer telemetry and manual simulation belong in the debug sheet.
- `.impeccable/mocks/decision/` contains exploratory mockups and the decision payload. They are **not approved production designs** unless the user explicitly selects one.
- The user subsequently delegated a native UI plan to 6.3 Astra and implementation to 6.1 Sol. The current implementation follows `.impeccable/ui-plan.md`; `DESIGN.md` records its pine-tabletop and ivory-die system. Keep the earlier mockup board separate from this implemented direction.
- Use the `impeccable` skill for further design work. Present mockups and get approval before replacing the shipping visual world. Preserve working sensor behavior during UI changes.
- Keep native navigation and controls, Dynamic Type, accessible contrast, 44-point touch targets, and honest unavailable/permission states. Verify layouts in Simulator screenshots, including large text and supported orientations.
- HTML files in the mockup folder are design-only artifacts, not permission to implement the product as a website.

## Signing, deployment, and reporting

- Discover the current physical device; do not reuse historical UDIDs or assume ownership from a device name.
- Preserve existing signing settings unless the task requires a change. Never request passwords or export private keys into the repository.
- Zero **valid** signing identities does not prove the private key is absent. Inspect matching identities and certificate-chain trust before recommending certificate revocation.
- Do not revoke certificates, alter keychain trust, or install to another device without clear authorization.
- Device builds require a valid signing identity and provisioning profile; launching may also require Developer Mode, an unlocked device, and user trust of the developer profile.
- Separate build, test, install, launch, and hardware-validation outcomes in reports. If a step fails, give the actual error and next action without declaring the whole path successful.
- Do not discard user changes or commit generated builds, signing secrets, provisioning profiles, or DerivedData.
