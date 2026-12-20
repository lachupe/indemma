---
id: "FIX.570"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "fix-570-redhorn"
stage: "handed-over"
branch: "claude/fix-570-redhorn-af8dcf@16512f7ad8555bd2457b8233abfae3ec13b03080"
worktree: "fix-570-redhorn-af8dcf"
stage_note: "Gated (quick_gate PASSED, handover_check ok), PLEASE LAND sent; needs a bake. Fixed: the heap rules (found leaf, heap names, barrier gap). Not fixed: cliff slab is FIX.1095's rock door face; pale boulder look awaits FIX.568's design call."
assignment: {"session": "06c08ddc-b958-40ea-b458-83df25f4564d", "name": "fix-570-redhorn", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-570-redhorn-af8dcf", "branch": "claude/fix-570-redhorn-af8dcf@16512f7ad8555bd2457b8233abfae3ec13b03080", "started": "2026-12-20T09:52:21Z"}
---

# FIX.570 — Redhorn Pass 15257: dark wall slabs on the cliff face, the loose-rocks heap north tiny, white boulder ring
## Goal and scope

The user, 2026-11-20, at The Redhorn Pass 15257 (Misty Mountains), picture
`keep/finds/user-pictures/2026-11-20-redhorn-pass-15257.webp`: "This is really broken. This walls on the wand,
smaaaaaall rocks to the north and nothing else."

The words: "The trail twists east and south hugging the mountain side ... at the top of the would-be treeline; a few
haggard firs dot the view ... naught of vegetation but low shrubs and harsh grass." Exits [north] (a door named
`looserocks`), east, south. Panel: "Drawn: snow deep ground · haggard firs · low shrubs and harsh grass · heap north:
loose fallen rocks rock".

Seen: (1) tall dark flat slabs stuck on the cliff face above the trail ("walls on the wand"): wall or door-frame pieces
hung on rock, not rock; (2) the north exit's loose-rocks heap is a few small stones, while a `looserocks` door closing a
mountain pass should be a big rockfall the trail is blocked by; (3) the pale low-poly boulder rings again (FIX.568);
(4) no haggard firs to speak of: one green low-poly blob.

## Acceptance

- No wall or frame pieces on a rock face: a closed side over a cliff is the cliff.
- A `looserocks`/rockfall door is a heap that fills the way (wide, knee-to-head high), in the rock's colour.
- The pass reads as its words: trail, shrubs and harsh grass, a few haggard firs, snow.
- Check the class: other rooms with dark slabs on cliffs, other rockfall doors.

## Handoff / resume

Updated: 2026-11-20 02:20 CET
Commit: none
Next action: a worker after FIX.569 (with or after FIX.568: the boulders share the cause)

## Validation

Named checks: tests/test_rock_edges.py covers rock sides; a new test: test_cliff_no_wall_pieces.py (to be written by the fix: a closed side over a cliff draws no wall or frame pieces, and a rockfall door draws a heap that fills the way).

## Capture

Capture rooms: 15257
Look from the south at the cliff face, then from the north at the loose-rocks heap.
## State note (2026-12-17, old bugs batch 9)

Still open; four visual parts, not judged without pictures of today's main. Since filing: FIX.568 (white boulder rings) and
FIX.569 are done; redhorn_pass_smoke holds that the looserocks door is a door in a bank of rock with the bake's cover, hidden
from 15257 (no cave mouth). The latest picture found, storage/wide-1203/lane6/laptop/wide-15257.png (2026-12-03), still shows
pale grey boulders round the slope, many small dark stones, one green bush and no firs. Pictures wanted: 15257 overview,
play-north (the looserocks heap), side-east (the cliff face over the trail).
