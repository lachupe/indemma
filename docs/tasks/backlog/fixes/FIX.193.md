---
id: "FIX.193"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.193"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.193 — quick_strip_smoke red on main: the game time's room under the minimap
## Goal and scope

`tests/quick_strip_smoke.gd` (fast tier, no map) red on main: in the fast-tier runs on edf756540 (2026-10-15, aza desktop,
`tests/run_all.sh --tier=fast`) and alone on 414237e1e:

```
ERROR: and no room is kept for it under the minimap: only the game time's
ERROR: switched off: no strip, nothing ranked, the room under the minimap unchanged
ERROR: switched on, with nothing to do: the side panel starts under the minimap and the game time, at 228
ERROR: with the strip showing nothing moves, and the panel is clear of it: [P: (1214.0, 228.0), S: (200.0, 280.0)] under [P: (615.0, 704.0), S: (192.0, 20.0)]
ERROR: switched off the side panel has not moved; the log, on the other side, may open as high as before
```

Log: `/home/aza/mume/storage/long-edf756540/base-fast/quick_strip_smoke.log`. Package fast-hud of mume-da, branch `mume-da/fast-reds`.

## Acceptance

- quick_strip_smoke green on main, its expectation updated with the superseding commit cited or the code fixed; no check weakened
  without the commit that superseded it.

## Validation

`./run.sh --headless --script tests/quick_strip_smoke.gd`; `tools/quick_gate.sh` with the package's six tests at handoff.

## Decisions and evidence

**Bisect** (git bisect run --first-parent from 2eec44c91 (2026-10-09, the fast tier green on the aza desktop) to 414237e1e, matching the test's own failure line, each step run alone (`./run.sh --headless --script tests/<name>.gd`, nice 19)): first bad `b8b3b0b05` (Arrange HUD left column and add independent room/log resizing, 2026-10-11), on main's first parent.

**Stale expectation.** b8b3b0b05 moved MUME's game time to the top-right corner above the minimap and made
`Hud.under_map()` `map_corner.end.y` (docs/hud-layout-resize.md). The test still added `GAME_TIME_HEIGHT` under the map.

**Fix:** tests/quick_strip_smoke.gd: `under_map()` and the side panel's place taken from `map_corner.end.y`; the first check
also asserts the game clock stands above the minimap. Nothing else changed.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: be3761ef9 on mume-da/fast-reds
Implemented: test only; see Fix above
Validation: before: red alone on 414237e1e (5 errors, 89 checks); after: green alone, 89 checks
Next action: none
Blockers / unverified: none
Proposed TODO / changelog text: quick_strip_smoke: the room under the minimap follows b8b3b0b05 (the game time above the map); test only.
