---
id: "FIX.570"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "fe197ebf9b16 2026-12-20"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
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

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NOT-FIXED fix: 16512f7ad8 (rockfall heap only); check: test_edges_door_look, barrier_rocks_smoke (not read in detail) why: of the four reported faults only the looserocks heap has a fix naming this ticket (pale rings are FIX.568, done). No commit addresses "walls on the wand" slabs on the cliff or the missing haggard firs; record 12-17 "Still open; four visual parts". The planned test_cliff_no_wall_pieces.py does not exist in the commits. not checked: current look of 15257.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 15257-side-north and 15257-close show the north heap now as a pile of boulders, but 15257-side-north still has tall pale flat slabs standing on the cliff behind the heap and 15257-overview/play-north still show flat slab-like pieces and pale boulders on the cliff above the trail; the room panel in all four pictures reads 'Missing: haggard firs' (one fir right of the heap in side-north, small conifers in play-north), so the reported cliff slabs and missing haggard firs remain.

Look at: room 15257, cliff face above the trail and the north exit heap, eye height from the trail

Pictures:
- <storage>/verify-queue/deepseek-1224/b03/FIX.570/15257-play-north.png
- <storage>/verify-queue/deepseek-1224/b03/FIX.570/15257-side-north.png
- <storage>/verify-queue/deepseek-1224/b03/FIX.570/15257-overview.png
- <storage>/verify-queue/deepseek-1224/b03/FIX.570/15257-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Right now: the dark flat slabs are gone; the north heap is a real pile of boulders. Still wrong: tall pale pointed boulders stand along the cliff behind and beside the heap (15257-side-north), and there is one fir where the words say haggard firs dot the view (the panel itself says 'Missing: haggard firs').

## Note 2026-12-24

Re-fix 2026-12-24, fix/570-refix-1224 @ b73be214ea. Cause of the tall pale pointed stones: way_looks.gd hang_rock_screen() (the secret door's cover on 15257 north) still stretched kit boulders to 3.4-4.2 m; it now uses BarrierRocks meshes unstretched, 2.5-3.4 m, barrier material and shades. NOT done: the haggard firs. readings.json mume:16224941 suppresses the tree (FIX.596: it hung 1.76 over the slope); restoring firs needs placements on flat ground, a bake and redhorn_pass_smoke, all closed. The panel's 'Missing: haggard firs' stays. Unrun: Godot, tests (outdoor_doors_smoke, barrier_rocks_smoke, redhorn_pass_smoke), gate, bake, screenshots. A picture must show: from 15257 north, a knee-to-head bank of rounded/chipped rock matching the barrier beside it, no thin pointed spires, and no view through to 15279.

## Review 2026-12-25

fix/570-refix-1224 @ b73be214ea not landed: 15257 north is drawn by course_cover(), not by hang_rock_screen(), so the change does not touch it and lowers 52 other secret-door screens (against FIX.492). Next: find what draws the tall stones of 15257-side-north.png (the side's own pieces or the found door's heap leaf). storage/bake-review-1221/checks/review-nobake-b-1225.md

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: pale boulders by the heap, one fir at 15257. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
