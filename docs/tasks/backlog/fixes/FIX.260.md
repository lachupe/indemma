---
id: "FIX.260"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.260"
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.260 — Release bake loses the Gulf of Lhun's sea: a fresh sea_mask drops 104381, 104383, 110683
## Goal and scope

A fresh bake keeps the Gulf of Lhun's sea: its sea mask is the shipped one (917955 texels) and the rooms 104381, 104383,
110683 stay the sea's. Owned: tools/planes_faces_stage.py (the planes-and-faces stage of tools/world_bake.py).

## Acceptance

- A trial release (`bake/release.sh --run --out=DIR`) writes a sea mask equal to the shipped one: 917955 texels,
  no texel of the shipped sea lost.
- sea_colour_smoke and waterfront_smoke green with the trial installed as data/world; the ledges still shipped.

## Validation

Trial release of 44ade69e1 on the desktop (storage/tmp/fix260/world, release.log): exit 0 in 1308 s, verify ok,
sea_mask 917955 texels, none lost against the shipped mask (storage/tmp/seadiff.py), 28 of 44 planned ledges shipped
(16 left to ladders, too steep). With the trial installed as data/world in a desktop worktree: `tools/quick_gate.sh
--max-files=2000 sea_colour_smoke waterfront_smoke redhorn_pass_smoke`: tests 5 of 5 passed; python 2 reds that only an
unpublished trial has (test_store_check: world.json's grid is not in the store; test_readings_sides: a trial does not
rebuild readings_sides.json); the release (store push, readings_sides rebuild) clears both.

## Decisions and evidence

Cause: 12536ff73 (2026-10-20, "the tiles keep off the sea") made planes_faces.py's tiles, and word_cliffs.py, keep off
the sea through `sea_mask.bin` read from the world folder the stage writes into. A release into data/world found the
previous release's mask there; a trial's new --out folder (and release.sh's stage-1 land folder) found none, so the
tiles painted their river label (blue 200) over the gulf's sea water (255): 318 texels in the gulf turned river, the
flood fill (sea_mask.sea_mask(), water joined to the box's edge, rivers not crossed) stopped there, and the stage's own
mask at its end lost 404 texels. Fix: the stage writes the mask from the classes.bin this bake wrote, before the tiles
(`write_sea_mask()`), and again after them as before; the bake never reads an earlier bake's mask. A real release into
data/world now behaves as a trial does.

## Shipped-world check (2026-10-24)

Main d1161d94e's data/world: sea_colour_smoke and waterfront_smoke green with the map (2 of 2, desktop
storage/tmp/fix262g/sea-tests). Captures (gulf-104381, gulf-104383, gulf-110683, gulf-far): the gulf's sea draws in the sea's blue with
its waves, and the shore's sand along it (FIX.262 item 7, branch); by eye the sea's blue ends on a straight north-south line
at the gulf's head where the dark water of the river and the harbour by 110683 begin, the views' centres on the dark
side. Left open for the user's look.

## Handoff / resume

Updated: 2026-10-23 (Europe)
Commit: fix/260-gulf-sea (see the queue's hand-over line)
Implemented: planes_faces_stage.write_sea_mask(), called before the tiles and after them.
Validation: above.
Next action: the coordinator lands it and runs the batch's one release bake (ledges, pits, sea mask; dry run first).
Blockers / unverified: the release's own sea look not seen by eye (no capture); found_fresh after the release's found pass 2.
Proposed TODO / changelog text: "FIX.260: a fresh bake keeps the Gulf of Lhun's sea. Since 10-20 the planes stage kept
its tiles off the sea through the mask an earlier bake left in the output folder; a trial's new folder had none, and the
tiles drew river across the gulf (404 sea texels, rooms 104381, 104383, 110683 lost). The stage now makes the mask from
this bake's own classes before the tiles."

## Evidence (the coordinator, 2026-10-23, from mume-00's hand-over of 2026-10-22, queue item 8)

The shipped `sea_mask.json` was made by `tools/sea_mask.py` on 2026-10-18 (917955 sea texels); every trial bake of main's
code writes its own (917551), and the Gulf of Lhun rooms 104381, 104383 and 110683 drop out, so `sea_colour_smoke` and
`waterfront_smoke` go red on the next release. Not caused by terrain/ledges-pits. Earlier trial suites missed it (they
swapped only the heights). Owner: mume-00 (bake). The user, 2026-10-22: the release bake for ledges, pits and the
sea mask waits for this fix, one bake for the batch; until then main ships 0 ledges and the 10-18 sea mask.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: e903d4322 (2026-10-23) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: write_sea_mask() in tools/planes_faces_stage.py:236 is the fix; stage note: landed e903d4322 (10-23).
