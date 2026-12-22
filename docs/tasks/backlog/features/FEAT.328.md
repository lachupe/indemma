---
id: "FEAT.328"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.328 — Landmark props on the distance dial: a room's one striking thing (standing stone, cairn, statue, ruined tower, lone rock) stays one and readable far off

## Goal and scope

The user, 2026-11-20, after FEAT.319 (a room's one named lone tree stays one landmark tree far off): "Do we have more of such
small, little landmark thingies we could render?" - "Ok, add this ticket."

A room whose words centre on one striking thing marks that thing as a LANDMARK: exactly one, counted, full size near, keeping
most of its size far off (never below a readable size on screen), never culled before its room. Split out of FEAT.297 part 3
(LANDMARK on the dial: 1.0 -> about 0.8), WITHOUT the buildings (those stay with the special objects / sockets topic).

Candidates by a rough word count over the room texts (2026-11-20; outdoor filter not applied, so some are indoors):
standing stone / menhir / monolith / obelisk ~95 (456, 588, 1807), statue ~127 (22, 736), cairn / burial mound / barrow ~61
(3978, 4951), lone great rock / boulder / crag ~85 (221, 504, 587), ruined tower / watchtower ~34 (3427, 5590), shrine / altar /
stone circle ~59 (1532, 1596), fountain ~61, ruined arch ~12 (3989, 5088), well ~203, signpost / milestone / waystone 9
(7540, 10531), gallows / gibbet 4 (3951, 10965). Script: storage/tmp/landmarks.py on arch.

Today: many of these are already props (the props bake reads the room words), but props are not on the distance dial; far off
they are small or gone with the room.

## Steps

1. Which props the props layer already marks per room (amount `one`, the kind), and which landmark words it misses; the word
   list lives with the props bake's reading rules, not in the game.
2. One dial class LANDMARK in DistanceDial / PiecePlacer (the one owner of dial classes, FEAT.306 B; beside COUNTED of FEAT.319):
   count fixed, size floor, a screen-size floor far off; HorizonView's far landmarks agree at the hand-over.
3. The props layer's landmark mark read by the game; one per room.
4. Pictures near and far: a standing stone, a cairn, a ruined tower, a statue, a lone rock.

## Acceptance

- Rule: a landmark's count is the same at every dial value; its drawn size never falls below its floor; near unchanged.
- Rule: no source outside the placer assigns the class (tests/test_dial_class_forbid.py).
- By eye: the five kinds above read as themselves from about five rooms away.

## Decisions and evidence

- Step 1 (2026-11-20, worker): the props layer already holds what is needed; NO bake. Its items carry the kind and `amount`
  (`one` by default) read from the words: outdoors (not INDOORS/CAVE/TUNNEL) amount-one items of standing_stone 46 rooms,
  cairn 84, statue 53, boulder 254, ruins 166, stone_circle 18, well 74, gallows 2 (storage/tmp/lm328.py on arch). The
  rules' `landmark: true` (data/props/rules.json) only marks name rules, not items; the game picks. Missing from the words:
  nothing for these kinds; a "ruined tower" is the `ruins` prop (1991 Ruined Tower), no tower prop of its own.
- One class LANDMARK (DistanceDial 9), not COUNTED: decided by worker, 2026-11-20. The numbers must differ: a landmark has a
  screen-size floor (`pixels` 24 of its own height, reached over `ramp` 0.8 of t, at most `most` 8 times its size) that the
  shader's COUNTED pieces do not have, and the spec's 1.0 -> 0.8 (`size_far` 0.8). data/render/distance_dial.json
  `classes.landmark` and `landmark_kinds` (standing_stone, stone_circle, cairn, cairn_chamber, statue, boulder, ruins,
  roofless_watchtower, amon_sul_tower_stump, gallows, well, signpost, fountain).
- The rule (PiecePlacer.landmark_of()): of a room's props as MapProps.build() stood them (not an arranged set), a landmark kind given as one (amount one, no stated count,
  not a copy nor a seeded accent), the tallest where several; one a room at most; only rooms on the dial (DialRanks.on_dial).
  A prop is a node, so DialFollow.hold_landmarks() scales its holder each frame by DistanceDial.landmark_at() (only where the
  held sizes apply: third person, the figure's room on the dial), lod_bias = the factor (never under 1); PropDetail.keep()
  takes off its small-piece end, so it is drawn as far as its room. HorizonView not touched: beyond the window the room and its
  prop are not built at all.
- Found, not changed (near unchanged is this ticket's rule): the props ignore the item's size word. "A Large Cairn" (13016)
  stands a 0.52 m cairn, "A Huge Rock" (8572, massive) and "At a Large Boulder" (10005) a 0.72 m boulder
  (tools/props_placed_dump.gd, storage/feat328/placed.json.gz). Proposed TODO: a landmark's near size by its size word.

## Handoff / resume

Updated: 2026-11-20 (CET)
Commit: see the branch feat/328-landmark-props (the landing's SHA in the CHANGELOG)
Implemented: LANDMARK class on the distance dial for a room's one striking prop (rule above); smoke rules in
tests/piece_placer_smoke.gd (one at every t and tier, the tallest landmark kind given as one, size between floor and most,
never under its pixels past its ramp, lod_bias covers the scale, drawn as far as its room); the forbid test names LANDMARK.
Validation: piece_placer_smoke and test_dial_class_forbid green; tools/quick_gate.sh green. Pictures on arch, before and after
(play, far = size 300, from5 = the figure five rooms off looking at it): ~/mume/storage/feat328/before (play, far),
before2 + before3 (from5), after4 (all, the landed code; after1-3 the tuning: pixels 30 and hold.ramp at first, grown
one or two rooms off, then 24 px over a 0.8 ramp). Rooms: 16293 standing stone (from 16469), 13016 cairn (from 12955), 1991 ruined
tower = ruins (from 2113), 5878 statue (from 5909), 10005 lone rock (from 10010). Near views unchanged (pixel diff: a few dozen
pixels); from five rooms the cairn, the boulder and the ruin read where before they were a few pixels or nothing; the 2 m
standing stone read already and keeps its size; in the far view every landmark is a readable lump beside the held figure.
Next action: the user looks at the pictures (after4 against before/before2/before3).
Blockers / unverified: whether 24 px (pixels) and the 0.8 ramp suit the user's taste; boulders (254 rooms) are the most
common landmark and read as dark rock lumps far off.
