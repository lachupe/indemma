---
id: "FIX.412"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.412 — Worn paths through hedge and wood gaps painted on the land (entrance rule R1)
## Goal and scope

A way through a hedge or fence, or into a wood, with no door and no gate words is a plain gap (entrance rule R1,
storage-notes/p22/ENTRANCES-BRIEF.md). The user wants a worn path through it, but painted on the land (ground colour or decal
along the way), not laid as pieces. The bake's flat earth patches (`path` role, side_frame.path_pieces()) were removed in
FEAT.67 step s33b2: on a slope they read as stepping stones (storage/tmp/s33b2-ent/captures/after/hedge566o.png). Owned: the
land paint of the gap's way; FEAT.67.

## Acceptance

- A hedge, fence or wood gap shows a trodden strip on the ground through the gap, following the slope, with no stones or patches.
- Gaps with a door or a named gate keep their posts; nothing is added to the side pieces.

## Validation

Captures of 566 (An Animal Track, south) and two more hedge gaps on a slope; the side tests.

Named checks: a new test: test_hedge_gap_path_paint.py (to be written by the fix: a gap without door or gate words gets land paint along its way and no placed pieces).

## Decisions and evidence

- Raised by the FEAT.67 entrance-rules step, 2026-11-08. Undo of the patches: the s33b2 commit on feat/67-entrances.

## Handoff / resume

Updated: 2026-11-08 (Europe/Berlin)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing
Validation: none
Next action: pick a land-paint route (ground shader or decal)
Blockers / unverified: none

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: e17f76eda (2026-11-08) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Capture

Capture rooms: 566
Look from the south at the gap in the hedge.
