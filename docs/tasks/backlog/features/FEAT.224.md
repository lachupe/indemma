---
id: "FEAT.224"
kind: "feature"
status: "done"
priority: "P1"
area: "rooms/caves"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.224 — A cave mouth on flat ground stands in a raised hill or rock with the cave as an instance behind (replaces T13's hole in a ring of boulders)
## Goal and scope

The user, of the room west of 5533 (a row of rocks, a strange grey circle on the ground, empty behind it) and of River Bottom (FIX.406: a ring of stones on the floor with a round grey circle): it is meant as a way into an underground cave. The user's design: raise the ground into a hill or rock, with a cave mouth and rock covering it, and the cave as an instance behind. "This will be a very common case."
This replaces FEAT.144 T13's "on flat ground a hole going down with a rocky ring". The land rise is the bake's (P2.2: the landform field / side land); the mouth's look is the edge record's (FEAT.217); the client places the mouth in the face the bake raised.


**Scope widened 2026-11-10 (the user via the coordinator: "very important to get it right"):** FEAT.224 is now every
INSTANCE: each space's TYPE (cave, lair, nest, house, hut, tent, camp, orc camp, village, fort, city, temple, tower,
talan, Ent place ...; one generic icon/model per type where none fits, never nothing), a `site` per space (FEAT.228 R7:
every entrance with its room, side, kind, setting, facing, door, group), the representation recipes per type (a cave
mouth in solid rock; palisade or walls with a gate; a simple house or tower door; a tent on a levelled patch; a nest in
its tree ...) and the bake laying every entrance and shaping the land round it (land, edges, sides, props steps). The
user: "these places need to be handled during the bake. They need and deserve embedding into the world." FEAT.228's
site/building/icon research is done here; the Pony-style special buildings, the Ost-in-Edhil complex, plinths and new
icon kinds moved to FEAT.229. Design: storage-notes/followup/feat224-entrances-plan.md, "R1 design"; tool
tools/readings_instances.py; prompt indemma-knowledge prompts/instances-in1-2026-11-10.md; pilot
storage-notes/followup/feat224-pilot.md.

## Acceptance

- A cave entered from flat open ground stands in a raised hill or rock outcrop the bake lays, with the mouth in its face and rock over it; no hole in the ground, no ring of boulders.
- The cave itself is an instance behind the mouth.
- A rule test on made-up land; the hole path (CaveHole on flat ground) deleted.
- Every space has a `site` from the instances table (data/overlays/readings_instances.json, a hand file over it); a space
  with no site is a red in the census; every portal way has a baked entrance laid by the side bake.

## Validation

Rule test; off-screen pictures of 5533 west and River Bottom.

## Decisions and evidence

From the user's in-game look, 2026-11-09 late (storage-notes/coordinator/USER-LOOK-2026-11-09.md).
- 2026-11-11 user decisions: a cave way on flat ground gets a hump, preferably a rock formation (the reading's `mouth` setting: rock_face/outcrop/fissure raises rock with the face toward the room, hillside a grassy knoll, hole raises nothing, bank a face in the bank for water). The bake half is part of FEAT.226 (hills phase) and writes the edge record `mouth`; do not extend src/runtime/world/model_footing.gd or CaveMouth.rises further (FIX.422/425's runtime answers are thrown away by this); FIX.425's water test becomes the bake's test. Follow up deletes CaveHole, rises() and the model_footing land decisions after. Sources: storage-notes/reviews/fable-bugs-mapedits-bake-2026-11-11.md finding 2; fable-render-land-plan A1, B1.3; fable-reading-land-canyons (mouth rows). Plan: docs/current/plan-landscape-2026-11.md.

## Handoff / resume

Updated: 2026-11-11 (Europe/Berlin)
Commit: feat/224-cave-mouths (step A eecf9e6f9: portal `mouth`; R1: tools/readings_instances.py; R1b:
tools/readings_instances_group.py)
Implemented: step A; R1 design, rule pass, pilot; R1b: the instances reading folded into reading v2 as group kind
`instance` (prompt gri-2 in indemma-knowledge, test runs $0.23), the miniature/instance/world question, the user's
re-reads (storage-notes/followup/feat224-entrances-plan.md "R1b"); gather fixed (rejected spaces, child ways)
Validation: tests/test_readings_instances_group.py; test runs checked (feat224-pilot.md "R1b")
Next action: no separate R2 (the full run is inside the reading v2 run, FEAT.225); bake work on rules + test rows
Blockers / unverified: the user: underground miniatures to instances?; the 4 secret-worded nameless hidden doors

## Update 2026-11-13 (ThinkPad worker, tickets from the user walk)

State (frontmatter stays open, not done): the entrance epic reads finished but most of it sits on unlanded branches (user walk 2026-11-13; S9). Unlanded as of 2026-11-13: feat/224-entrances-joint 8f5a23949 (not on remote; TW11 mines with no mouth about 65 caves, RC3 hidden door keeps its named gate/door look, TW15 every drawn doorway gets a door (42 with none), TW16 side bake walls up a hidden door's gap (6187), mouth tones 120256); Rough Cavern feat/224-rough-cavern 8b8f27bd3 (rock spire + iron gate); RC4 fallbacks place a piece instead of refusing it (553 Inside a Tree TW10, building_fronts inside fallback ratchet 26 -> 24); TW14 size words ignored; TW13 cave mouth leaf never opens; TW6 (86, a 20 m doorway), TW7 120307, TW8 120663, TW9 120826, the 648 slab; doors under the land (120965, 111371); TW1c (87 tower gap); TW12 (709 hut drawn as a stone enclosure). Record branch plus landed SHA per item; an item is done only when its SHA is on main. New related tickets: FIX.483 (slab door class), FIX.485 (portal arch), FEAT.274-FEAT.276.

## Update 2026-11-14 (arch worker, intake)

MAPEDIT.588 (553 Inside a Tree drawn as a dwarven building / a hut) is TW10 of RC4 (fallbacks): verify it when RC4 lands.

## Update 2026-11-15: feat/224-entrances-joint 8f5a23949 closed out (by the coordinator's word; FIX.531's worker)

Its 10 unlanded commits held against origin/main 0e093fea0. None is carried; the branch and its worktree can go.
- 26de4af92, eace3a959 (mouth frame tone by the bake, the face beats the region): dropped, superseded by FIX.517 (13646887b: mouths
  are drawn in the rock of their place, never a face's ochre), the opposite rule, landed later.
- 419acc3db (mouths framed from the room's real middle), 410627636 (cell_plate in bake/mouth_plate.py): dropped, superseded by
  FIX.511's mouth_land.middle() (and FIX.531's beyond_of()).
- 2feff1337 (entrances_smoke BURIED_KNOWN 2, named stood-front air): dropped: a ratchet raise over main's 0; the named air is
  tests/model_float.gd on main (FIX.511).
- 869853a18, a90f68b9b (TW11, TW11b: a mine's way in is a seated mouth): dropped here: FIX.515 (fix/entrance-placement cc89007cb,
  at gate, held on the pocket ratchets) seats every front cut, mines among them; re-measure the mines when it lands.
- cb8c80d74 (TW15: every doorway has a door record with a leaf): dropped, superseded by FIX.512 (EdgeWays._door_unmapped(); doors
  census a_door_no_leaf 39 -> 0). Left on main's shipped table: 5 door-drawing faces with no leaf (1919 N, 7990 W, 17262 W,
  97059 N, 113504 E), a FIX.512 follow-up.
- c59efd1d7 (RC3: HIDDEN decides found-ness, never the look): dropped, superseded by FIX.512 (DoorLook.seen_leaf(); a_read_hidden 76 -> 0).
- 3a05b0ec2 (TW16: a hidden door keeps its gap and entrance row): dropped, superseded by FIX.512 (side_frame.whole_of(); a_wall_and_door
  212 -> 0); it conflicts with FIX.496/496b/530's side code in 7 files.

## Answered 2026-11-25 (via the Coordinator)

- "underground miniatures to instances?": answered by the user on 2026-11-10 (instance over miniature): "default instance; underground
  always". Underground miniatures become instances.
- The 4 secret-worded nameless hidden doors: to check against the rule landed in s1125l (fix/seen-face-door-17342: a one-face hidden way
  with no door record on its seeing side is a plain secret) before asking the user.

## Refresh 2026-12-22

The raised hill with an entrance on flat ground is built by FIX.1173 (landed 8cfaff737d, 2026-12-17, unverified) under ADR 0401. Left here: underground miniatures as instances, and the four hidden doors.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
