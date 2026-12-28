# AirDice · native iPhone stage

## Direction contract

**THESIS:** A shared tabletop die, not a sensor dashboard.

**OWN-WORLD:** Pine-black ground, matte ivory face, pine pips, mint actions, amber simulation; native SF typography and navigation.

**STORY:** Check the real connection, set up AirPods when needed, physically shake and settle, then read one result and the last five throws. Simulation lives in Debug.

**FIRST VIEWPORT:** Native inline title and two utility actions; unboxed status; a single large ivory die in flexible central space; a reserved caption and recovery action; recent rolls anchored near the bottom. Landscape uses two columns; accessibility text scrolls naturally.

**FORM:** Planner-selected consumer stage, delegated by the user: “plan a good ui using 6.3 astra and implement using 6.1 sol.” Earlier exploratory mockups remain unapproved and independent.

**FINISH:** unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance

## Implementation plan

**Mode: Operate.** The phone lies flat between players. From the opposite seat, the only high-contrast object should be a single warm ivory die. From the near seat, a player can check the AirPods, recover from a connection problem and read the last five throws. The physical gesture is the primary action. This is a proposed direction from the tabletop brief, independent of the exploratory boards.

## Composition — `ContentView.swift`

- One uninterrupted, deep pine-black playing surface, edge to edge. Use a very broad, stationary radial wash from `#193B34` under the die to `#0A1716` at the edges, radius about 75% of the short screen dimension. No illustrated table, outlines, inset wells, glow, panels or bottom bar. Keep the stage dark in either system appearance.
- Keep `NavigationStack`, transparent inline bar, centered **AirDice** in native headline. Leading `questionmark.circle` opens AirPods setup; trailing `slider.horizontal.3` opens Sensor Debug directly. Native buttons, meaningful VoiceOver labels and 44 pt minimum hit areas. Use SF Pro throughout. Primary `#F6F3E9`, secondary `#B4C8C0`, action tint `#92E5C7`, caution/simulation `#FFD28A`. Use semantic roles, strengthen secondary text for Increase Contrast, system labels/backgrounds on sheets.
- Lay out within the remaining safe area, 24 pt side margins (16 compact). A centered, unboxed status line just beneath the bar: `airpods` symbol, 8 pt gap, `.subheadline.weight(.medium)`. Neutral while waiting, mint symbol only when live, amber warning symbol for faults. Never rely on color alone.
- Give the middle all flexible space. In portrait aim the die center at 42–45% of available height. Side = `min(0.64 × safeWidth, 0.40 × availableHeight, 292)` pt (~250 on a 393 pt phone). Center the caption 26–32 pt below it, `.title2.semibold`, sentence case, centered multiline. Allow one supporting `.body` line or native text action. Reserve the caption area so completion doesn't move the die. No touch-to-roll affordance.
- Anchor history 20–28 pt above the bottom safe edge. Center a max-360 pt wide strip; align **Recent rolls** (`.subheadline.semibold`, secondary) to its leading edge. After 12 pt, show `lastFiveResults` newest first in five equal columns. Use `.title.weight(.medium).monospacedDigit()` numerals directly on the table, newest bold ivory, older secondary, unfilled positions a short muted horizontal dash. No tiles, hashes, counters or extra timestamps. Empty: replace the entire row of slots with “No rolls yet” in secondary `.body`. For simulated entries put amber “Sim” in `.caption.semibold` below each number; reserve that baseline to prevent jumping. Read the strip in order, e.g. “Latest roll, four, simulated”; hide empty slots.

## The die — `DiceView.swift`

Draw a single face, square to the viewer at rest, not an app icon. Continuous corner radius 15% of side. Matte ivory from `#FFFCF0` upper left to `#EDE7D8` lower right. A matching silhouette `#C9C1AE` offset down 2% gives one thin visible lower edge. Ground it with a close contact shadow (black 25%, 5 pt blur, y 5) and soft cast shadow (black 22%, 22 pt blur, y 14). No inner rectangle, shiny rim or per-pip shadows.

Reuse `pipPositions(for:)`; centers at 24%, 50%, 76%, solid ink `#102521` circles 14% of side, ace 18%. **Before any roll**, use the same full ivory form with a centered dark pine `airpods` engraving at 36% of side instead of a ghost six. This is the signature first-run image: it identifies the controller without showing a false score. Hide engraving and individual pips from accessibility; expose one combined stage description.

Drive movement only from presentation state. Replace recursive `asyncAfter` on captured view values with `.task(id:)` keyed by active roll and Reduce Motion, cancellation-aware sleep, no `repeatForever`. During motion cycle a fixed sequence of intermediate faces every ~110 ms with alternating ±7° rotation and a small lift. Ease toward level on settling. On completion show the model value immediately; one restrained 200 ms return to rest keyed to the newest result ID, including repeat values. On cancellation return to the previous face or engraving without a result flourish. Reduce Motion: static engraving while rolling, immediate reveal. Never announce intermediate faces.

## Status and copy

Keep connection independent from the latest result. `HeadphoneMotionService.start()` sets `.ready` and `isStreaming` before any samples; simulation sets the view model to `.result` even offline. Observe the service directly (`@ObservedObject` in a child); require active streaming, `sampleCount > 0` this session, `sampleAge` in 0…3 seconds and no waiting/unavailable service state for live messaging. Re-evaluate elapsed time even when callbacks stop, e.g. a scoped periodic `TimelineView`. Use the same truth for the debug streaming readout. Never infer permission denial or Bluetooth connection from absent samples.

| State | Status line | Beneath the die |
| --- | --- | --- |
| No device / first launch | Waiting for AirPods | Connect your AirPods · **Set up AirPods** text button |
| Updates requested, no sample | Checking for motion… | Hold AirPods in your hand · **Set up AirPods** |
| Error, stale or no first sample after 3 s of checking | Motion unavailable | Check AirPods setup · **View instructions** |
| Confirmed permission denial | Motion access off | Allow motion access · **Open Settings** via the public app settings URL |
| Fresh and idle, first throw | Ready to roll | Shake your AirPods · “Hold them outside your ears.” |
| Real rolling / settling | AirPods active | Rolling… / Let them settle |
| Completed | AirPods active during cooldown, then Ready to roll if fresh | Rolled 4 |
| Manual test | Preserve actual hardware status | Simulating… then **Simulated roll: 4** in amber |

Use actual values. Keep the last completed face through a disconnect, caption “Last roll: 4” or “Simulated roll: 4”, with recovery action below. Connection errors outrank live labels. Hide physical rolling animation on loss of freshness. Identify simulation in progress explicitly from the debug action until completion (not from the previous roll's flag); use `rollHistory.first?.isSimulated` for the settled result. Announce each result once by ID. Never present “Ready” just because cooldown ended.

## Sheets and handoff

- Setup: native grouped `List`, Done, short numbered steps. Connect compatible AirPods; Settings → Bluetooth → ⓘ beside AirPods → turn off Automatic Ear Detection; hold outside ears; wait for “Ready to roll,” shake and let settle. Explain that some models/firmware stop sending motion outside the ears even with this setting off. Remove obsolete LIVE badge directions. Keep technical errors in debug.
- `DebugView.swift`: first section **Manual test**, native **Simulate Roll** button, disabled while rolling. Use existing `simulateRoll()` and dismiss to show the labeled stage. Preserve telemetry, experimental controls and bounded logs below. Keep the state object and tracking lifecycle on the stable parent. No changes to sensor acquisition, detector, cooldown, outcome generation, permissions or history storage.
- Compact height: use a two-column composition, die left (at most 72% of remaining height), status/caption/history right. For accessibility sizes allow wrapping, switch history to a vertical list if needed, use a vertically scrolling single column when content cannot fit. No font caps, clipped labels or forced single lines. Normal portrait fits without scrolling.
- Build and launch on a discovered iPhone Simulator. Inspect actual screenshots of first launch, setup, debug, labeled simulated result and populated history, compact portrait, both landscape directions and accessibility text. Check Reduce Motion and repeated identical outcomes. Show the running stage and capture evidence. Only real hardware can validate live readiness, shaking, settling and interruptions.
