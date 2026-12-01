---
id: "FIX.726"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.726 — 113239 S: its closed side is keyed on 113238's line 3 cells away (a one-way far jump), so no wall stands at the room
## Goal and scope

Found by B5 step 4 (caves/b5-shared-walls, side closers census): 113239's south side is a closed side whose edge is a one-way far jump
keyed on 113238's line, three cells away, so the side pieces stand on that line and nothing stands at 113239's own south side. Not a
height fault (B5 step 4's shared-wall rule cannot reach it): the edge key's geometry.

## Acceptance

- A closed side is keyed and laid on its own room's line; a far jump's edge does not move a closed side's wall away from the room.
- side_closers_census: 113239 S closed.

## Validation

python3 tools/side_closers_census.py on a baked world; a look at 113239.

## Decisions and evidence

Block B5 (docs/tasks/blocks/BLOCKS.md).
