---
id: "FIX.195"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.195"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.195 — effects_strip_smoke red on main: the group's place beside the frame
## Goal and scope

`tests/effects_strip_smoke.gd` (fast tier, no map) red on main: in the fast-tier runs on edf756540 (2026-10-15, aza desktop,
`tests/run_all.sh --tier=fast`) and alone on 414237e1e:

```
ERROR: the group right of the player's frame at the top, with an effect on the character: (359.0, 30.0) beside [P: (8.0, 8.0), S: (335.0, 98.0)]
ERROR: the frame holds all its icon rows, and the group stays beside it: (359.0, 30.0) beside [P: (8.0, 8.0), S: (335.0, 98.0)]
```

Log: `/home/aza/mume/storage/long-edf756540/base-fast/effects_strip_smoke.log`. Package fast-hud of mume-da, branch `mume-da/fast-reds`.

## Acceptance

- effects_strip_smoke green on main, its expectation updated with the superseding commit cited or the code fixed; no check weakened
  without the commit that superseded it.

## Validation

`./run.sh --headless --script tests/effects_strip_smoke.gd`; `tools/quick_gate.sh` with the package's six tests at handoff.

## Decisions and evidence

**Bisect** (git bisect run --first-parent from 2eec44c91 (2026-10-09, the fast tier green on the aza desktop) to 414237e1e, matching the test's own failure line, each step run alone (`./run.sh --headless --script tests/<name>.gd`, nice 19)): first bad `b8b3b0b05`, on main's first parent.

**Stale expectation**, the same cause as FIX.194: the group stands under the top status row since b8b3b0b05
(y 30, not EDGE_PAD 8).

**Fix:** tests/effects_strip_smoke.gd: both checks take the top status row's foot + EDGE_PAD for the group's y; x and the
frame's icon rows checked as before. Applied after merging origin/main's FIX.188 checks (night/hud-session), untouched.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: b6ad6992c on mume-da/fast-reds
Implemented: test only; see Fix above
Validation: before: red alone on 414237e1e (2 errors, 86 checks); after: green alone on the merge with origin/main, 90 checks
Next action: none
Blockers / unverified: none
Proposed TODO / changelog text: effects_strip_smoke: the group's place follows b8b3b0b05 (under the top status row); test only.
