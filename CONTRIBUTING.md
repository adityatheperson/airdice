# Contributing to AirDice

Small, focused fixes and reproducible hardware reports are welcome.

## Before opening a pull request

1. Read `AGENTS.md` and preserve the native SwiftUI/MVVM structure.
2. Build the AirDice scheme and run its tests on an available iPhone Simulator.
3. Add a regression test when changing roll detection or state coordination.
4. For UI changes, include actual Simulator screenshots at normal and large text
   sizes. Check portrait, landscape, and Reduce Motion.
5. Keep unrelated changes, build outputs, signing material, and local Xcode state
   out of the pull request.

Do not substitute phone motion for headphone data, generate outcomes from
orientation, or report simulated results as real hardware rolls. Keep
experimental thresholds adjustable and simulation clearly labeled.

## Reporting hardware behavior

Include:

- iPhone model and iOS version.
- AirPods model and firmware version.
- Whether Automatic Ear Detection was disabled.
- Whether readings continue **outside the ears**, including sample age and rate.
- Steps to reproduce, expected behavior, and what actually happened.
- A redacted Sensor Debug screenshot or relevant bounded event-log entries.

Do not include device serial numbers, UDIDs, Apple Account details, certificates,
private keys, or passwords. Out-of-ear streaming is not guaranteed; a report of
unsupported hardware is useful evidence, not necessarily an application defect.
