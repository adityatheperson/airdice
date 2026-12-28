# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Users

Board game players and tabletop groups gathered around a physical game table (Catan, backgammon, family board games, tabletop RPGs) using an iPhone laid flat on the table as the shared dice tray while passing or shaking Apple AirPods in hand as physical dice controllers.

## Product Purpose

AirDice turns compatible Apple AirPods held outside the user's ears into a physical dice-rolling controller. Shaking or tumbling the AirPods in hand triggers a motion-detected roll via Core Motion (`CMHeadphoneMotionManager`) and reveals a true uniform random die face (`1...6`) on the iPhone screen when the AirPods settle.

## Positioning

Physical shake-and-settle dice rolling driven by live AirPods IMU motion (`CMHeadphoneMotionManager`) outside the user's ears — motion determines *when* a roll occurs and settles, while `Int.random(in: 1...6)` guarantees fair, equal-probability outcomes without deriving the face from resting angle or falling back to iPhone accelerometer motion.

## Operating Context

- Used on a tabletop alongside physical boards, cards, and tokens, often viewed at an angle by multiple players around a table in warm indoor evening lighting.
- Requires compatible AirPods (Pro, Max, or 3rd gen+) with Automatic Ear Detection disabled in iPhone Bluetooth settings so IMU samples continue streaming while held in hand.
- Includes a dedicated Sensor Debug & Calibration sheet for inspecting live rotation/acceleration magnitudes, finite-state machine transitions (`IDLE` → `ROLLING` → `SETTLING` → `COOLDOWN`), adjustable experimental thresholds, event logs, and manual simulation (`Simulate Roll`).

## Capabilities and Constraints

- Native iOS 17+ SwiftUI application with MVVM architecture, zero external dependencies, and no backend or accounts.
- Primary home screen is a pure, consumer-grade tabletop stage focused on the die, recent roll history (last 5 rolls), connection status (`Ready to Roll`, `Waiting for AirPods`, `Motion Unavailable`, `Rolling`, `Result`), and setup guidance.
- Developer/testing chrome (live 3-axis telemetry, threshold sliders, bounded event log, and `Simulate Roll` manual test mode) remains accessible for testing without cluttering the consumer stage; simulated rolls are always tagged and never falsely report AirPods motion connected.
- Requests only `NSMotionUsageDescription`; never fabricates sensor data if hardware stops streaming outside the ears.

## Evidence on Hand

- Working Core Motion service (`AirDice/Services/HeadphoneMotionService.swift`), hysteretic roll-detection state machine (`AirDice/Logic/RollDetector.swift`), observable view model (`AirDice/ViewModels/DiceViewModel.swift`), and 16 passing unit tests (`AirDiceTests/`).
- No commercial claims, testimonials, or external brand assets; all visuals must remain honest to the single-die tabletop controller experience.

## Product Principles

1. **Tactile Tabletop Presence:** The iPhone screen acts as a physical dice tray on the game table — legible from across the table, grounded in real materials, and free of developer dashboard clutter.
2. **Honest Hardware Telemetry:** Never fake connection status or substitute iPhone motion; make AirPods connection state and out-of-ear setup effortless to understand.
3. **One Roll, One Fair Outcome:** Hysteresis, minimum rolling duration, settling verification, and cooldown ensure one physical shake produces exactly one fair 1–6 result.
4. **Consumer Stage First, Instrument on Demand:** Keep the main stage focused on rolling and recent history while preserving full sensor diagnostics and manual simulation one tap away.
