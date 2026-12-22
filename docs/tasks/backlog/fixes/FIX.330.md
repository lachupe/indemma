---
id: "FIX.330"
kind: "fix"
status: "done"
priority: "P1"
area: "ground/bake"
renamed_from: []
owner: "unassigned"
closed: "2026-11-01"
---

# FIX.330 — Release 2026-10-31b left three map reds at FIX.308's places: the Old Castle's door under its hill, the Fornost catacomb's foot, Bree-hill's plate floors
## Goal and scope

The verifier's map tier at 5fcc442f3 (after release bake 2026-10-31b, 67bcf164f, which shipped FIX.308's land and
ARCH.26) has three reds at the places FIX.308 changed. Its bisection named 3579bedde, the merge of main into the FIX.329
branch; that merge only brought the release in, so the cause is the release. Logs:
`.git/verifier/runs/5fcc442f3/map/{entrances,catacomb_entrance,height_invariants}_smoke.log`.

1. `entrances_smoke`: "space:the-old-castle 3985 east (rule) its front's ground 14.50 over its base 12.90 at
   (3453.9, 452.4)". The castle hill (land_hand.json LH.6) rose 3985 Sloping Path from 12.16 to 14.20 (moved6.txt); the
   Old Castle is drawn `footing` draped on the hill (layout_hand.json space:the-old-castle), yet its base at the door's
   side reads 1.6 under the land there (`ModelFooting.base_at()`).
2. `catacomb_entrance_smoke`: "3965: on the ground, its foot sunk into it: -0.03, ground -0.48". 3965 Inside the Fallen
   Walls rose +0.12 in the same release.
3. `height_invariants_smoke`: "every plate's floor reads exactly at its centre: 4 off of 18627": 118162 1.066,
   118161 1.066, 4035 1.02, 118169 0.373. 118161/118162/118169 (the pipe-weed miniature by the Bree icon, 240,-92..-90)
   rose +4.48 by heights_hand.json in FIX.308; 4035 is not in the release's moved list.

Not this ticket: buildings_smoke (room 17826 into 17271's lid, ARCH.26 slice 1), with mume-7f on fix/buildings-lid-17826.

## Acceptance

- The three smokes green on a trial bake, then in a release; the rules themselves unchanged (they hold for any map).
- The user's look at the Old Castle's door, the Fornost catacomb and Bree-hill's pipe-weed rooms.

## Validation

The three smokes on a trial bake's world (`bake/release.sh --run --no-push --out=... --no-found`); the release
joins the next batch (the water track's, mume-7f), not one of its own.

## Decisions and evidence

- found.json is fresh after the release (`found.gd status`: exit 0), so a second found pass does not fix them.
- None of 3985, 3965, 4035 is named in FIX.308's overlay changes; 118161/2/9 are in heights_hand.json.

## Diagnosis (2026-10-31, arch agent; probe on main 58cebcd70, not committed)

Two causes, both land FIX.308 changed under a miniature:

A. **One level for a miniature, several floors in the bake** (reds 1 and 2, and 4035 in 3). The ruins of Fornost are the
   miniature space:a-space-in-fornost-1 (52 rooms, cell 216,-28; `level.floor` "cells"). The client stands every room of
   it at one level, the median of the land under its rooms (`LayoutLand.settle_on_land()`): 12.946. The bake gives each
   room its own floor and lays a flat plate under each at it (heights.json: 3984 and 3985 14.20, 3965 12.28, 4035 12.16),
   because LH.6's castle hill and its hold (land_hand.json, "at the ruins' level (3984/3985, 15.0)") raised the land under
   the miniature's west rooms. So 3984/3985 are drawn at 12.946 under land at 14.4-14.6: the Old Castle's side door at
   3985 east is a waymark standing on 3985's drawn floor (`LocalSpaceRoot.configure_portal()`, `inside`), 1.6 under the
   land (entrances_smoke); 3965's entrance foot is in the land at its spot (catacomb_entrance_smoke). The castle model
   itself (draped) is not the buried piece.
B. **Plates broken after they were laid** (118161, 118162, 118169 in 3). The pipe-weed miniature space:field-of-pipe-weed
   stands at its hand level 9.25 (heights_hand.json) and the bake's floors agree (9.25), but the land at those rooms'
   centres is about 1.07 off: a step that writes the land after the plates (FIX.308's notes name `hold_summits()`, the
   last step that writes the land, with Bree-hill's rise) changes the plates under them.

Fix at the source, not per room (AGENTS principle 1), the choice for the user or the bake owner:
- A: the bake lays one plate level for every room of a miniature that stands by its cells (the client's rule, read from
  the same place), or a land stamp leaves a miniature's footprint at the miniature's level; with LH.6's hold value set
  to that level (12.9, not 15.0) as the least change.
- B: no land step after the plates writes under a room's plate (hold_summits() skips plate cells), with a bake verify
  check so the release refuses it instead of the map tier finding it.

## Handoff / resume

Updated: 2026-10-31 late CET (arch agent, the integrator)
Commit: branch fix/fix330-release-land-reds (not landed: it changes the baked land, so it ships with the water release batch)
Implemented: A, the user's choice "Hill stops at ruins" (2026-10-31): LH.7 (land_hand.json summits) holds at 12.1, under
every ruins floor it reaches, not 15.0. Trial 1 (12.9): entrances_smoke green, the hold still lifted 4035's plate. Trial 2
(12.1, `~/mume/storage/bake-runs/fix330/trial`, verify passed): entrances_smoke green; height_invariants only B's three
(118161/2/9, mume-7f's water stage 4b); 4035 fixed.
Left: catacomb_entrance_smoke, unchanged by LH.7: 3965's ruin stands 0.35 OVER the ground drawn at its centre (foot -0.03,
ground -0.38; the check wants the foot within 0.05 over to 1.0 under). The ruins miniature stands at the median of the land
under its 52 rooms (12.95), pulled up by four rooms the bake floors at 14.20 on the castle hill (3964, 3966, 3984, 3985;
unchanged by LH.7, so LH.6's hill or the floor solve sets them), while 3965's own land is 12.36.
Trial 3 (2026-10-31, water/track afc53e23c with 4b + this branch's LH.7, `~/mume/storage/bake-runs/fix330-4b/trial`):
entrances_smoke and height_invariants_smoke green; catacomb_entrance_smoke red as everywhere (main, trials 1-3, and
mume-7f's 4b-only trial run here: the same foot -0.03, ground -0.38), so 3965 is neither A's hold nor B's. The bake floors of
the ruins' cell are the same in all (28 rooms 12.36, 20 at 14.20: 3962-3980, 3984, 3985 ...; median 12.36), while the
client stands the ruins at 12.946, which is no bake floor: the level is not settle_on_land()'s median of the plates (look
at place()'s mean of the footprint's cells and the skip conditions in settle_on_land()).
C, 3965 (2026-10-31 late): the cause was the bake's terraces. surface_plates.miniature_terraces() made one terrace per group
of touching rooms, so the ruins (space:a-space-in-fornost-1, 52 rooms) fell into 13 groups at 12.36 and 14.20, while the
client stands a miniature at one level. Fix (2caa24217, 1ec0d1860): world_bake passes {room: space} of the parsed spaces
(bake/spaces.spaces_of(); all 761 realised rooms are in one space each) as `miniatures`, and a miniature's realised rooms
are one terrace, touching or not (tests/test_miniature_terraces.py). Trial 4 is void (it read spaces_source, which holds
no `spaces`, so nothing changed). Trial 5 (`~/mume/storage/bake-runs/fix330/trial5`, verify passed): 204 -> 159
terraces, 17 miniatures merged; only Fornost changes level (20 plates 14.20 -> 12.36, the ruins one terrace at 12.36),
room floors in heights.json unchanged. catacomb_entrance_smoke and entrances_smoke green; height_invariants only B's three
(118161/2/9). water_verdict census against trial 2: all rules the same but R1 4064 -> 4068, one worst place lower
(13.2 -> 12.87 at (2104, 5232)).
Next action: none. Shipped in release 2026-11-01b: catacomb_entrance_smoke and entrances_smoke green on its pack.
Blockers / unverified: B (118161/2/9) is mume-7f's stage 4b; the release joins the water batch.
