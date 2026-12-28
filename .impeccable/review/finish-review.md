# AirDice finish review

## Targeted verdict pass — current

**Disposition: SHIP for the scoped native UI/design handoff.** All three required fixes are resolved in implementation; no further visual rebuild or recapture is required for these findings. This is not hardware-release certification or complete interaction/accessibility validation.

| Original required fix | Status | Evidence |
| --- | --- | --- |
| Six threshold sliders lack accessible identity/value | **Resolved (code)** | `DebugView.swift:155–172`: the shared slider helper applies an explicit accessibility label containing the parameter and units, plus a two-decimal accessibility value. All six call sites use the helper. Actual VoiceOver adjustment remains untested. |
| First-launch caption instructs rolling while offline | **Resolved** | `ContentView.swift:225–241`: waiting, checking, unavailable and live captions now describe their respective next steps via `MotionConnectionPresentation`. Current `phone.png` visibly says “Connect your AirPods” beneath the engraving while waiting. Last-result and simulation captions remain intact. |
| Debug uses result/request status as connection truth | **Resolved (code + waiting render)** | `ContentView.swift:13–37` defines the shared resolver; both stage and `DebugView.swift:38–40` use it with the same tracking-request timestamp. Freshness requires streaming, samples, no error, a non-waiting/non-unavailable state and age in 0…3 seconds. Debug now names the row “Motion connection”; `debug.png` shows waiting/no samples. Simulation/result state cannot independently make this resolver live. |

Also resolved in code: accessibility-sized history now uses the same combined latest/previous, value and simulation labels as standard history (`ContentView.swift:254–265`).

**Recapture assessment:** inspected current `phone.png`, `debug.png`, `phone-result.png`, and new `phone-compact.png` (reported iPhone 17e). First launch now has the finished flat engraving and correct recovery instruction. Both result captures keep simulation explicit and hardware status honestly waiting; compact portrait shows no visible clipping or collision. Previously reviewed large-text, setup and both landscape captures remain valid layout evidence for unchanged layouts, not new runtime verification of every changed state.

**Documentation:** inspected `DESIGN.md` and `.impeccable/design.json`. They document the implemented native world, shared connection logic, accessibility semantics and motion behavior, distinguish documentation previews from production UI, and identify screenshots as Simulator evidence rather than shipped raster artwork. They explicitly retain the missing dedicated permission-denied/settings-link state and current rolling-keyed return animation rather than claiming full planner-contract fidelity.

**Evidence limits retained:** successful rebuild and 16 passing tests, including added result/isRolling and connection assertions, are reported by the implementation session; this reviewer did not rerun them. No automated design detector ran. Background Simulator tap input remained a no-op, so actual toolbar taps, sheet dismissal, manual-test navigation and slider adjustment are not end-to-end verified. No real AirPods streaming, freshness, shaking, settling or interruptions were validated. VoiceOver traversal, largest text sizes, full five-entry history, Increase Contrast, runtime Reduce Motion and consecutive identical outcomes remain outside independently verified evidence. Previously noted settling-animation and confirmed-denial presentation deviations remain documented, nonblocking limitations of this scoped verdict.

No application code changed in this pass. The historical assessment below is retained for traceability; its required-fix disposition and obsolete first-launch/compact-evidence gaps are superseded by this section.

---

## Initial assessment — superseded where noted above

**Initial disposition: FIX, then targeted recapture. No visual rebuild.**

Independent, code-led native iOS **Operate** review against `.impeccable/ui-plan.md`, not a raster-comp comparison. The user delegated the visual choice to the planner; earlier exploratory mockups are not the approval baseline. No application files were edited. No automated design detector was run.

## Contract assessment

The core direction is convincingly implemented: pine-black tabletop, one dominant matte ivory die, pine pips, mint native actions, amber simulation, SF typography, restrained history, and developer instrumentation behind a native sheet. The result reads as an actual iPhone app rather than a web dashboard. Portrait and both supplied landscape compositions have clear hierarchy and no visible collision. The large-text result switches history to a readable vertical presentation.

The consumer surface has low cognitive load: one focal object, contextual setup recovery, and progressively disclosed diagnostics. The shared-table player can read the result immediately; a first-time player can find setup; an accessibility-dependent player still encounters gaps below.

## Required fixes

1. **P1 — Give every experimental slider an accessible name and meaningful value.** `AirDice/Views/DebugView.swift:150–165` renders its title and number as separate siblings of `Slider(value:in:step:)`; the slider itself has no label. VoiceOver users cannot reliably identify which parameter they are adjusting. Use the native Slider label initializer or explicit accessibility label/value including units. Verify all six controls with VoiceOver or the accessibility inspector. This is a UI-only repair.

2. **P2 — Make the first-launch caption describe the actual next step.** `AirDice/Views/ContentView.swift:201–210` returns “Roll your AirPods” for every non-live, no-result state. It therefore prompts the physical gesture while the status says waiting, checking, or unavailable. The contract instead calls for “Connect your AirPods,” “Hold AirPods in your hand,” or “Check AirPods setup.” Keep the contextual recovery button, retain the last result after disconnect, and derive both status and caption from the same presentation state. Do not infer permission denial from absent samples.

3. **P2 — Make Debug’s connection status use the same fresh-sample truth as the stage.** `AirDice/Views/DebugView.swift:35` displays `viewModel.motionStatus`, which may be `.ready` before the first sample or `.result` following an offline simulated roll. Calling this “Status” within “Connection & Telemetry” makes it appear to describe the hardware. The supplied debug screenshot only covers waiting and cannot demonstrate correctness in these cases. Display a clearly named, freshness-qualified motion status; keep any detector/result status separately identified. Do not change sensor acquisition or the detector.

## Lesser contract deviations

- `DiceView` receives only `isRolling`, not settling state or result ID. Consequently it continues the same ±7° cycle during settling rather than easing level, and its completion transition is keyed to the rolling Boolean rather than newest-result identity. The cancellable task, immediate model-face reveal, and Reduce Motion branch are sound foundations. The planned settling behavior remains unimplemented; verify consecutive identical outcomes before claiming full motion-contract completion.
- The explicit confirmed-permission-denial / Open Settings presentation described in the plan is absent. Current service state does not expose confirmed denial. Treat this as an outstanding state-coverage limitation, not permission to infer denial or expand this UI review into a service rewrite.
- Accessibility-sized history loses the explicit combined “Latest roll … simulated” labels used in normal history (`ContentView.swift:223–233`). Apply equivalent combined labels when addressing accessibility.

## Accessibility and native craft

**Positive code evidence:** system text styles; native navigation, sheets, grouped lists, buttons and sliders; explicit 44-point toolbar/recovery targets; result announcements keyed to result identity; hidden intermediate pips; text-plus-symbol status; simulation identified in words as well as amber; increased-contrast secondary color; cancellation-aware rolling animation and static Reduce Motion presentation.

**Rendered evidence:** large text is legible without visible truncation in the supplied portrait result. The die remains the dominant high-contrast object. Setup explains Automatic Ear Detection without guaranteeing out-of-ear streaming. System sheet styling is appropriate; its grouped containers are functional native list structure, not decorative card clutter.

Not a full accessibility certification: VoiceOver traversal, slider operation, largest accessibility sizes, large-text sheets, Increase Contrast and Reduce Motion runtime behavior were not independently exercised. One accessible-size result does not prove all sizes or five-entry history fit.

## Evidence reviewed and limits

Reviewed actual runtime captures supplied for **iPhone 18 Pro / iOS 27 Simulator**:

- `phone-result.png`: one clearly labeled simulated result, honest waiting status, one history entry.
- `phone-large-text.png`: enlarged result and vertical history.
- `phone-landscape.png` and `phone-landscape-right.png`: supplied as opposite-orientation captures; both show the successful two-column composition. Pixel appearance alone cannot independently establish rotation provenance.
- `setup.png`: native setup sheet and compatibility caveat.
- `debug.png`: manual-test entry and waiting/no-samples diagnostics.
- `phone.png`: older first-launch render, provided as differing only in die compositing. Useful for layout/copy evidence, **not current first-launch finish sign-off**.

Build success and 16 passing existing unit tests are reported by the implementation session; this reviewer did not rerun them. Those tests do not establish UI accessibility, gesture success or hardware readiness. DEBUG-only review launch flags render real runtime screens and use the existing manual random-result action, not fake motion samples.

Toolbar taps, sheet dismissal and manual-test navigation were **not end-to-end verified** because background Simulator input was reported to be a no-op. Screenshots establish rendering, not successful user interaction. No real AirPods sampling, shake/settle, interruption or freshness behavior was validated on hardware.

Missing finish evidence: current first-launch capture; compact-phone portrait; fully populated five-entry history; runtime Reduce Motion and repeated-identical-result behavior; accessible controls and actual tap navigation. These are targeted verification gaps, not grounds to discard the visual direction.

## Acceptance after fixes

Keep the selected world. Repair slider semantics, offline caption hierarchy and debug connection truth; build again, verify native interactions, and recapture affected screens plus the current first-launch stage. Record missing coverage honestly if the Simulator input limitation persists. Complete `DESIGN.md` and raster provenance required by the direction contract before declaring the entire design handoff finished. This review approves the **direction and observed composition**, not unrestricted production or hardware readiness.
