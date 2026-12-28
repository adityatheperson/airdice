---
name: AirDice
description: A shared tabletop die with an honest AirPods connection state.
colors:
  pine-background: "rgb(3.9% 9% 8.6%)"
  pine-center: "rgb(9.8% 23% 20.4%)"
  ivory-text: "rgb(96.5% 95.3% 91.4%)"
  sage-secondary: "rgb(70.6% 78.4% 75.3%)"
  mint-action: "rgb(57.3% 89.8% 78%)"
  amber-simulation: "rgb(100% 82.4% 54.1%)"
  ivory-face-light: "rgb(100% 99% 94%)"
  ivory-face-shade: "rgb(93% 91% 85%)"
  die-edge: "rgb(79% 76% 69%)"
  pine-ink: "rgb(6% 15% 13%)"
typography:
  status:
    fontFamily: "System (San Francisco)"
    fontWeight: 500
  result:
    fontFamily: "System (San Francisco)"
    fontWeight: 600
  body:
    fontFamily: "System (San Francisco)"
  history-label:
    fontFamily: "System (San Francisco)"
    fontWeight: 600
  simulation-label:
    fontFamily: "System (San Francisco)"
    fontWeight: 600
spacing:
  caption-gap: "8pt"
  history-gap: "16pt"
  stage-top: "12pt"
  stage-bottom: "28pt"
  landscape-columns: "32pt"
components:
  setup-action:
    textColor: "{colors.mint-action}"
    typography: "{typography.body}"
  connection-status:
    typography: "{typography.status}"
  result-caption:
    textColor: "{colors.ivory-text}"
    typography: "{typography.result}"
  simulated-caption:
    textColor: "{colors.amber-simulation}"
    typography: "{typography.result}"
  die:
    textColor: "{colors.pine-ink}"
  recent-rolls:
    typography: "{typography.history-label}"
---

# Design System: AirDice

## Overview
**Creative North Star: "A shared tabletop die, not a sensor dashboard."**

A deep pine table holds one matte ivory die, with mint native actions and amber simulation labels. The consumer stage prioritizes the physical gesture, readable outcome, subtle connection status, and five recent rolls; diagnostics and manual testing live in native sheets.

This is documentation of the current iOS 17+ SwiftUI implementation, not approval of earlier exploratory mockups. The visual system is code-led: SwiftUI shapes, gradients, SF Symbols, and system controls; no shipped raster artwork. Screenshots are review evidence only, not production assets or proof of AirPods hardware validation.

**Key Characteristics:**
- One high-contrast die on an uninterrupted dark table.
- Native navigation and Dynamic Type text roles.
- Connection truth independent of simulated or previous results.
- Cancellable presentation motion; diagnostics on demand.

## Colors
The canonical values above preserve the actual Swift RGB fractions, rather than rounding the plan's hex suggestions.

- **Primary:** mint-action identifies actions and fresh-motion status; pine-background and pine-center form the table.
- **Secondary:** amber-simulation marks simulated captions/history and connection faults. Words and symbols distinguish these meanings.
- **Neutral:** ivory-text is primary stage copy; sage-secondary is supporting copy. Increase Contrast replaces this secondary stage color with ivory-text.
- **Die:** ivory-face-light → ivory-face-shade is the upper-left to lower-right face gradient; die-edge is its lower silhouette; pine-ink fills pips and the AirPods engraving (engraving opacity 0.78).
- The app and sheets request dark appearance. Sheets retain native List surfaces and semantic primary/secondary labels; do not replace them with custom table-colored cards.

## Typography
Use San Francisco through SwiftUI text styles, not fixed display-size substitutes. No custom font or line-height scale is defined.

| Role | Actual SwiftUI style |
| --- | --- |
| Inline navigation title | Native inline navigation title |
| Connection | `.subheadline.weight(.medium)` |
| Result / instruction | `.title2.weight(.semibold)` |
| Supporting copy | `.body`; setup action adds `.medium` |
| Recent rolls heading | `.subheadline.weight(.semibold)` |
| History numerals | `.title`, monospaced digits; latest semibold, previous regular |
| Sim marker | `.caption.weight(.semibold)` |
| Accessibility history | `.body`, monospaced result digits |
| Setup steps | `.headline` title, `.subheadline` detail, `.body` numbered marker |
| Debug | Body monospaced digits for values; caption monospaced event log |

The AirPods engraving is decorative, sized to 32% of die side; it is not a text role.

## Layout
- Keep `NavigationStack`, transparent inline bar, leading setup and trailing debug actions. Background alone ignores safe areas. Content scrolls with hidden indicators.
- Stage horizontal padding is 20pt below 360pt container width, otherwise 28pt; top/bottom padding uses the tokens above. Content minimum height matches the available geometry.
- Portrait: centered status; spacer minimum 36pt; die; 32pt below die; caption; spacer minimum 40pt; history. Die side is `min(width × 0.64, max(176, height × 0.40), 292)` pt.
- Caption is centered/multiline, with an 8pt internal gap and a minimum 92pt region aligned to the top.
- Landscape is selected by `width > height`, except at accessibility text sizes. Two equal flexible columns use a 32pt gap: die left, status/caption/history right with 24pt vertical spacing. Die side is `min(height × 0.72, 248)` pt.
- History is centered, maximum 360pt wide, heading-to-content gap 16pt. Five equal unboxed columns have 5pt numeral-to-Sim spacing; missing entries show muted dashes. Empty history shows “No rolls yet” in a minimum 58pt region.
- Accessibility sizes use the scrolling single column and vertical history rows (“Latest” / “Previous”), with no text-size cap. Setup step spacing is 14pt horizontally, 6pt between title/detail and 6pt vertical padding. Debug thresholds use native sliders.

## Elevation & Depth
The stationary table radial gradient is centered at `(0.5, 0.40)` with radius `width × 0.85`. The die alone receives custom elevation: black 25%, blur radius 5pt, y 5pt contact shadow; black 22%, blur radius 22pt, y 14pt cast shadow. Its lower silhouette is offset by 2% of side. Native navigation and sheets retain system rendering.

## Shapes
The die uses a continuous rounded square with radius 15% of side. Circular pips are 14% of side (ace 18%), centered at 24%, 50%, and 76% of face dimensions. No pip shadows, inset panel, or image texture. The table history is unboxed; native controls own their system shapes.

## Components
- **Die:** a noninteractive shared result, not a tap-to-roll button. Before the first result, show the AirPods engraving, not a score. Expose one VoiceOver label, hiding individual pips. Retain the model's completed face when connection freshness is lost.
- **Connection:** an unboxed centered Label, using `airpods`, or `exclamationmark.circle` for faults. Shared `MotionConnectionPresentation` resolves stage and Debug status. Freshness requires streaming requested, session samples received, neither waiting nor unavailable, no service error, and a last-sample age in 0…3 seconds. A 1-second `TimelineView` rechecks age. Labels are “Checking for motion…”, “Waiting for AirPods”, “Motion unavailable”, “AirPods active”, or “Ready to roll”; an API availability flag alone is not readiness.
- **Caption / recovery:** before the first result, waiting reads “Connect your AirPods”, checking reads “Hold AirPods in your hand”, unavailable reads “Check AirPods setup”, and live reads “Shake your AirPods”. Physical rolling reads “Rolling…” or “Let them settle”; completion reads “Rolled N”, or “Last roll: N” offline. Explicit manual testing reads “Simulating…” then “Simulated roll: N” in amber. Offline recovery is the native “Set up AirPods” action; there is no dedicated permission-denied/settings-link state in this implementation.
- **Recent rolls:** newest first, up to five; simulated entries always include “Sim”. Both standard and accessibility-size rows expose combined VoiceOver labels identifying latest/previous, value, and simulation; empty slots are hidden. Each new result ID triggers one announcement; intermediate animation faces do not.
- **Setup sheet:** native NavigationStack/List, Done, numbered instructions and hardware caveat. Turning off Automatic Ear Detection is a setup step, not a promise of out-of-ear streaming.
- **Debug sheet:** native List with Manual test first, then telemetry, detector state, experimental thresholds, and bounded 120-entry log. “Simulate Roll” is disabled while rolling and dismisses to the labeled stage. The shared freshness resolver supplies connection status; “Updates requested” is not a live-stream guarantee. All six threshold sliders expose explicit accessibility labels and two-decimal values.
- **Motion:** `.task(id:)` keys the die animation to rolling and Reduce Motion, cycles `[2, 5, 3, 6, 1, 4]` every 110ms, alternates ±7° tilt with 110ms ease-in-out, and lifts 5pt. Cancellation ends the loop; rolling state returns to rest with 200ms ease-out. Reduce Motion uses a static engraving during rolling and an immediate face reveal. The current return animation is keyed to rolling, not result ID.
- **Accessibility:** toolbar targets are at least 44×44pt; recovery has a 44pt minimum height. Native controls provide pressed, focus, disabled, dismissal, and navigation behavior. Status text/symbols and Sim labels carry meaning beyond color.

## Do's and Don'ts
### Do:
- **Do** preserve the single ivory die and unboxed five-result history.
- **Do** use native Dynamic Type roles, scrolling accessibility layouts, and explicit simulation labels.
- **Do** require recent real samples before showing readiness and preserve setup compatibility caveats.
### Don't:
- **Don't** move telemetry or manual simulation onto the consumer stage.
- **Don't** substitute iPhone motion, derive results from orientation, or imply simulation proves connectivity.
- **Don't** treat Simulator screenshots, builds, or unit tests as hardware validation.
