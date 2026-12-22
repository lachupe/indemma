---
id: "FIX.194"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.194"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.194 — group_frames_smoke red on main: the group's place at the top
## Goal and scope

`tests/group_frames_smoke.gd` (fast tier, no map) red on main: in the fast-tier runs on edf756540 (2026-10-15, aza desktop,
`tests/run_all.sh --tier=fast`) and alone on 414237e1e:

```
ERROR: right of the player's frame at the top, a region's gap from it, short of the minimap: [P: (433.0, 30.0), S: (414.0, 58.0)], [P: (433.0, 30.0), S: (200.0, 58.0)]
```

Log: `/home/aza/mume/storage/long-edf756540/base-fast/group_frames_smoke.log`. Package fast-hud of mume-da, branch `mume-da/fast-reds`.

## Acceptance

- group_frames_smoke green on main, its expectation updated with the superseding commit cited or the code fixed; no check weakened
  without the commit that superseded it.

## Validation

`./run.sh --headless --script tests/group_frames_smoke.gd`; `tools/quick_gate.sh` with the package's six tests at handoff.

## Decisions and evidence

**Bisect** (git bisect run --first-parent from 2eec44c91 (2026-10-09, the fast tier green on the aza desktop) to 414237e1e, matching the test's own failure line, each step run alone (`./run.sh --headless --script tests/<name>.gd`, nice 19)): first bad `b8b3b0b05` (Arrange HUD left column and add independent room/log resizing), on main's first parent.

**Stale expectation.** b8b3b0b05 put the group roster below the centred top status row and short of the
compass that now stands left of the minimap (`group_top = top_status.end.y + EDGE_PAD`, width to
`map_corner.x - 56 - REGION_GAP`; docs/hud-layout-resize.md: "The group roster leaves room for the indicator", "begins
below the status row").

**Fix:** tests/group_frames_smoke.gd: the group at the top status row's foot + EDGE_PAD, its width to the compass' left less
REGION_GAP, and a new condition that no card covers the compass; the frame overlap, card width and side-by-side
checks unchanged.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: 93281b4e4 on mume-da/fast-reds
Implemented: test only; see Fix above
Validation: before: red alone on 414237e1e (1 error, 43 checks); after: green alone, 43 checks
Next action: none
Blockers / unverified: none
Proposed TODO / changelog text: group_frames_smoke: the group's place follows b8b3b0b05 (under the top status row, short of the compass); test only.
