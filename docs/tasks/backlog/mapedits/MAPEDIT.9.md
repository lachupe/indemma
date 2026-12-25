---
id: "MAPEDIT.9"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.9"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "452-482"
implementers: ["1336db07-7756-4416-bf6a-30b07d0239d6", "Mapedits"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.9 The Redhorn Pass drawn as a round rock dome, not a pass

## Current triage

Missing pass/dome diagnosis was superseded by 2026-10-08 pictures; remaining south boulder slope is actionable and linked MAPEDIT.8.

Evidence: ["TODO.md:452 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 452–482

- **MAPEDIT.9 The Redhorn Pass drawn as a round rock dome, not a pass** *the user, 2026-10-05, screenshot standing in
  The Redhorn Pass (#15161, mume 6842039, 369,-151, after the Redhorn re-bake c9f5bd7a and R.3 P1b-P3)*: "Add this map
  bugs to todo" (no words beyond that; read from the picture, to be confirmed). The room stands on top of a smooth,
  faceted, sand-grey rock dome with a lone dark boulder on its crown and a few bushes stuck to its flank, steep slopes
  falling away on every side; no path is drawn, nothing reads as a pass, and the "steep slope covered by fallen boulders"
  that blocks the way south is not there as boulders. The words: "You can travel along a mountain pass north or west,
  but a steep slope covered by fallen boulders blocks your way south." Wanted (MAPEDIT.8's sense): a path on a ledge
  winding along the mountain north and west, cliffs or a boulder-strewn slope beside it to the south. Owner: Map soil
  (B.5 / R.3). Open questions: is it the dome shape, the missing path, the rock material, or all of these?

  Triage FIX.81 (Map soil, 2026-10-05) in docs/history/todo-done-2026-10.md.
  **Built on fix81-82-redhorn (2026-10-07), unseen (nothing rendered).** By the rule, map-wide: a road or trail of
  hill or mountain country (a way flagged ROAD between two rooms of one cell, one of them HILLS or MOUNTAINS, no
  secret door, no ledge; `TerrainFacts.way_sides()`) keeps a level bed through its rooms: 2.3 either side of its line
  the ground stands as the way's own line does (the even run from the room's middle to the side's middle), no hills
  on it, eased back to the ground as it lay by 5.4. 553 rooms, 970 ways (tools/pass_ground_probe.gd): rooms with
  hills standing on a way's line 508 -> 0; ways tilted across by more than 0.6 within 1.5 of their line 199 -> 68
  (those left at a bend's turn round the room's middle), over 2.0 18 -> 0; the rule moves a room's ground by more than
  1 in 184 rooms. 15161: its trail's bed is level across west (-2.0 at the side) and north (+2.0), where it tilted
  0.76 and 1.75; its south scree band is drawn (14 batches, 27 stones, drawn as scree). NOT changed: the room's span,
  66.5..80.0 as before -- that is the land's (the bake stands the land south of it 5.7 under its floor, 64.9) and the
  cliff's north-east corner, 9.3 over, where its floor meets 15162, 15163 and the cliff top 15164; and the trail's
  colour (a stony road's 0.30-0.43 grey on the mountains' 0.46 grey rock), which may be why "no path is drawn".
  **Open questions:** does the bed read as a pass now, or should the land south of 15161 rise (a bake hand entry,
  as B.5's drops)? Should a stony trail on rock be drawn paler or with a worn edge so that it shows?
  **Looked at 2026-10-08 (captures-2026-10-08/mountains/mapedit9-15161-play-before.png, -wide-before.png; the afters are the same).** No
  dome: the trail is drawn and reads, turning from west to north on a shoulder; a building stands north-west, a cliff
  mass east. Still wrong: south of the room the land is a wide smooth green-brown slope with a handful of small
  stones on its rim, not "a steep slope covered by fallen boulders" (the scree band is 25 stones on the side's line;
  the slope itself is the land's). Needs the bake's drop for 15161 south (MAPEDIT.8, a) and then boulders on that
  slope (a band cannot reach past its side).

## Handoff

### 2026-10-15 bake-mapedits (batch bake-mapedits: MAPEDIT.8, 9, 10, 11, 19, 23, 27, with MAPEDIT.16/18's land parts and LEGACY-the-redhorn-pass-and-the-great-gates; branch worktree-agent-a912028c11e0dbb07)

The one combined land bake (tools/world_bake.py into data/world, the user's approval of 2026-10-15), then tools/found_refresh.sh (found.json byte for byte as it was: nothing to refresh). Bake log, movers and scratch bakes: /home/aza/mume/storage/scratch-bake/bake-mapedits-2026-10-15/ (movers-tickets.txt: the rooms these inputs move; movers-drift.txt: what main's unbaked found footprints since 2026-10-11 move). Pictures (off-screen, xvfb-run, Forward+, shipped layers): /home/aza/mume/captures-2026-10-15/bake/<view>-before.png / -after.png.

State: open (the bake part awaits the user's eye). Built: the drop south of 15161, depth 10, reach 2.0 (the
"steep slope covered by fallen boulders"): the land beyond its south side now falls to 60.7 under the room's 70.7
(16 texels). Still open, not bake work: boulders strewn ON that slope (the scree band stands only on the side's line;
a band cannot reach past its side): props rules (data/props/rules.json) or a hand prop scatter. Pictures:
MAPEDIT.9-15161-play, -wide, -from-south (before/after). Undo: the 15161 drop line in bake.json out, bake again.

**2026-10-24 audit:** folds into FEAT.91 packages 16 and 10 (boulder slope south of 15161); trail bed and scree band already baked (990e0dfa2). Covered by FEAT.91.

## Root cause (2026-12-02)

Covered by FIX.791 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1394 (Boulders named on a slope stop at the room's edge and do not lie on the land beyond).

## Status 2026-12-23

Looked into today; it waits on FIX.1394 (boulders on a slope). side 15161:south has 5 rock + 2 tuft pieces; boulders on the slope beyond the cell are not data

## Outcome 2026-12-24: met

Its cause was FIX.1394, whose fix is on main (package nb1233 or before, checked 2026-12-24). Waits for a picture of this place.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
