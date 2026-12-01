---
id: "FEAT.381"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "feat/381-captures"
stage_note: "landed 2026-11-27; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.381 — Captures at a fixed frame rate: repeatable pictures for before/after pixel comparison
## Goal and scope

Two off-screen capture runs of one view on one commit should agree closely enough that a before/after check needs no
second run of main for the noise. Before this ticket they differed in about 44 % of pixels (1.2 % over 8; water 3.6 %).

The study's first reading was wrong: `--fixed-fps 30` alone is not enough. The frames each run needs to reach
`settled` vary by more than 150. So the console pins the clock at each `#shot` under a fixed step:

- no step smoothing (`OS.delta_smoothing`, `physics_jitter_fix`);
- the camera snapped onto its target;
- the shot taken on a multiple of `SHOT_ALIGN_FRAMES` (240, a multiple of 16), with shader `TIME` wrapping at that
  period (`time_rollover_secs`, set at run time);
- the light advanced to its target and applied (`MapLighting` re-applies only every REFRESH).

Owned paths: `tools/capture_console.gd`, `tools/lib/capture_console.gd`, `tools/capture_diff.py`, `verify_capture.sh`,
`render_capture_set.sh`, `batch_captures.sh`, docs/current/testing-and-tools.md.

## Acceptance

- Two `tools/verify_capture.sh` runs of town 117089, land 1578 and water 104369 on one commit pass
  `capture_diff.py --tolerance=1` on arch. Tolerance 1 %: the user, 2026-11-27, after the 0.1 % aim was not reached.
- Nothing in the game itself changes; only capture runs pin the clock.

## Validation

The repeat test on arch (`storage/f381f`, commit 9b98dce17 of the work branch), share of pixels over 8:

| View | Before | Now |
|---|---|---|
| water | 3.6 % | 0.12 % |
| land | 0.16 % | 0.16 % |
| town | 1.2 % | 0.60 % |

Earlier steps are in `storage/f381*`. `tools/quick_gate.sh` on arch.

## Decisions and evidence

Study: docs/perf/godot-features-study-2026-11-27.md section 1 and its correction.

The rest is left as a follow-up: town 0.6 % and land 0.16 %, on shadow edges. It is not tied to the clock; it might be
the order in which threads build things or the shadow atlas, but neither is confirmed.

Cost: each shot waits up to 8 s of game time for its frame boundary.

Movie Maker (`--write-movie x.avi`) stays useful for showing the user a recorded walk, not for checks.

## Handoff / resume

Updated: 2026-11-27 (CET)
Commit: see the branch feat/381-captures
Implemented: the fixed step in the three capture scripts, the pinned clock at each shot, `capture_diff.py --tolerance`, docs.
Validation: the repeat test above, on arch; quick gate on arch.
Next action: land (tools and docs only, no bake).
Blockers / unverified: the 0.6 % town remainder is not traced.
