---
id: "MAPEDIT.107"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.107"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.107 — Crevice in the Pass 15248: its west (and east) side a sheer cliff wall, not an approachable bank

## Request

Request: the user, 2026-10-25 (through the coordinator), verbatim: "15248 exit west is not walkable, looks like easilly
approachable. Make it a cliff wall".
Rooms / stable keys: 15248 Crevice in the Pass (mume:1707470; 374,-151; MOUNTAINS; north 15247 ROAD, south 116223 ROAD, no
west, no east); west 15167 The Redhorn Pass (mume:8078352; 373,-151); east 15253 The Redhorn Pass (mume:1177831; 375,-151).
Words (15248): "The path twists through a crevice in the mountain side, to the north and south it rises out of the natural
trench. The walls, east and west, are jagged and are too treacherous to climb."
Expected result: 15248's west side a cliff wall, a sheer rock face, unclimbable to the eye; east the same (the words).

## Edit and acceptance

Batch / shared handoff: branch mapedit/15248-crevice-walls (from origin/main 6bc91345b).

Seen on the shipped land (height_fine.bin along y = -151): 15167's floor 94.3, 15248's 101.7, 15253's 114.3. West: from 15167
the land climbs 95.5 -> 97.9 -> 99.7 -> 100.4 over the shared edge, about 45 degrees, 7 units over 8: a bank one could walk up.
East: 102.1 -> 104.6 -> 107.5 -> 112.2, about 60-65 degrees, 10 units over 6, rock: steep, but no sheer cut either.

Why the words made no cliff (a rule gap, not this room's): the words are read (package 16's barrier words, the reading's
side_kinds cliff east and west, data/sides/side_kinds.json cliff both, package 17), and tools/side_facts.py gives both sides an
`up 6` wall from them (the kind's default height). The land's cut comes from tools/word_cliffs.py, which skips a side where a
room stands beyond that is not over the top: the floors' order stood 15167 (no exit to 15248) 7 units BELOW 15248, so an up
wall there would bury its slope, and the side was left to the floors' slope (shipped heights.json: w ["up", 6.0, -5.75]).
The client then counted the fact as not held (the land falls, the words said rise) and drew the side as an open lip of rocks.

Fix (rule):
- tools/word_cliffs.py lay_on(): an up wall whose rooms beyond all stand TURN_LEAST (3) or more under its foot is laid as the
  step down to them: a drop of that step behind a cut on the foot line (row "turned"), a sheer face unclimbable from either
  room; a smaller step still cancels as before. tests/test_word_cliffs.py: the turn, and a slightly lower room still cancels.
- src/runtime/rooms/room_borders.gd fact_face_held(): a side fact is held where the land steps by half its height either way, so the
  turned drop (and a stated drop the land made a rise) is a cliff side bordered by its face, not a lip of rocks.
Census (static, MMapper cells and the shipped floors; the trial bake's word_cliffs report gives the real count): of 660 strong
up walls, 42 have their room across 3 or more lower and would turn (15248 west, 8349 south, 7234 north, 644 south, 7865 north
and west, 8582 east, 15266 east, 119101 north and south, ...); 43 a room a little lower (still cancel), 385 level or higher,
139 no room across. Client: of the shipped side facts, 33 sides step the other way by half or more (25 up, 8 down), 29 of
them on cut (C) sides; those become cliff sides where the land steps there (cliff_side()'s points).
East: the word wall's room beyond (15253) stands 12.6 over: the cut between the two is the existing over-the-top rule; the
shipped east is a steep rock rise without a cut. Unchanged by this rule; the captures after the bake will tell whether east
needs a hand fact (data/overlays/heights_hand.json) too.
Undo: git revert of the branch's commit (the rule, its tests, the client's held test).
Dependencies / unresolved choices: the next trial bake (the land's cut). The client's held test changes drawing today (the
lip of rocks on 15248 west goes where the shipped land steps there).

## Result and handoff

Status then: on the branch; needs the trial bake for the sheer face, then the user's look.
Captures: off screen, waiting for the machine (the trial bake held it): from 15167 looking east, from 15248 looking west.

## 2026-10-26: baked on the trial landing (land/trial-next-2026-10-26)

- The first trial bake skipped 15248 west twice: "a walk or water beyond" (fixed: a hand ledge's basis stands as a hand set_in's,
  word_cliffs.py) and "it would make a blade" (fixed: the strip is let down through surface_blades.unblade() and recounted).
- The release (6) cuts the west drop. The cut's new edge left a terrain stone of 15258 hanging 0.97 (redhorn_pass_smoke): terrain
  stones now settle on RoomBorders.footprint(), as the rock runs do. Pictures from 15248 looking west and a low orbit on the
  landing's page; the user's look is still to come.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
