---
id: "FIX.137"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.137"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1316-1319"
stage: "user"
stage_note: "verified by shots 2026-11-22: Code on main: one stepped six-segment red bar in both the marker and the fight line (target_marker.gd:66-80, 146-152; target_bar.gd:220 uses TargetMarker.SEGMEN"
---

# FIX.137 Fighting mob health uses a strange presentation

## Current triage

Newest 2026-10-11 live-play user request; no completion evidence inspected. Preserve separate issue and stated acceptance.

Evidence: ["TODO.md:1316 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1316–1319

- **FIX.137 Fighting mob health uses a strange presentation** *user report, live play, 2026-10-11*.
  Use consistent red health bars with a segment for each condition progression. Unless the game's stages have
  changed, the order from lowest to highest is **Dying → Awful → Bad → Wounded → Hurt → Fine → Healthy**.
  **Dying** is only the final roughly one-pixel sliver, not a full segment.

## Handoff / resume

Updated: 2026-10-15 (night-occupants, branch night/occupants)
Found: two presentations of the opponent's health disagreed. The opponent marker over the figure
(`src/runtime/hud/target_marker.gd`) drew seven separate small marks, best first, with only the word's own lit (gold, or
danger red from "bad" on); the fight line's bar (`src/runtime/hud/target_bar.gd`) drew a hatched "estimate" fill at the middle
of the word's hit-point range (`CharVitals.share_of_word()`), switching to the danger colour at bad/awful/dying.
Implemented: one stepped red bar in both. `TargetMarker.steps_of()` / `fill_of()`: six segments, Awful (1) to
Healthy (6), filled from the left; Dying a one-pixel sliver; unknown word fills nothing. The marker draws it
(`draw_health()`, 158x6 px, segments 2 px apart, the palette's `hp` red on `bar_back`); the fight line's VitalBar uses
`segments = 6`, the same share, not hatched, no danger switch.
Validation: `tests/hud_action_block_smoke.gd` (steps and shares, green); `tests/bottom_bars_smoke.gd` now checks the
target bar's Hurt as 4/6, unhatched, six segments (green). bottom_bars_smoke has 4 failures that are on main too
(mode/alertness/wimpy row: "a dash in each cell ...", "the wimpy from the stat ...", "the mood, the effort and the
alertness ...", "an aggressive mood is highlighted"); not this record's, not touched.
State then: needs-verification (drawn). Look live: fight anything; the marker over it and the fight line's bar should both
be red, stepping down a segment per condition word, with a sliver at Dying.
Proposed changelog: FIX.137 a fought mob's health is one red bar in six steps (Awful to Healthy), Dying a sliver.
