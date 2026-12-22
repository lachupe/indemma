---
id: "FEAT.92"
kind: "feature"
status: "superseded"
priority: "P1"
area: "feature"
legacy_id: "FEAT.92"
owner: "unassigned"
closed: "2026-10-24"
---

# FEAT.92 — Display rule: a Miniature where 2-3 rooms fit one cell, else an Instance (FEAT.83 step 9)
## Goal and scope

FEAT.83 step 9's display rule ([DESIGN.md](../../archive/space-model/DESIGN.md) line 10, §2.6 point 5, §2.7, §3.2 row 9;
AGENTS.md "Prefer an Instance; a Miniature only where two or three rooms must fit one cell"): a space is drawn as a
Miniature (its front Portal a window, its rooms drawn scaled in the parent, walked in place) where its rooms fit one
cell, otherwise as an Instance; a hand's `display` always wins. Until now the layout kept "today's rule": a miniature
wherever the fit found free cells holding the space at 0.25 or more, whatever its size.

Code: `LayoutPlacement.rooms_rule()` (tools/found_gd/layout/layout_placement.gd), called from `place()` and, for spaces entered up
or down, `Storeys.place_vertical()`. Switch: `LayoutPlacement.DISPLAY_BY_ROOMS` (false); the environment's
`MUME3D_DISPLAY_RULE=rooms|fit` overrides it for the census and the captures. Every space keeps what the rule would say
(`rooms_rule`, `rooms_rule_by`), also where a hand settles it. Census: `tools/display_rule_census.gd` + `.py`.

The rule as built (no hand `display`):
- `MINIATURE_ROOMS` = 3 or fewer rooms (all storeys) whose footprint holds them at the miniature floor (0.25; 0.2 for a
  spot inside the anchor room) -> miniature, `display_by` "rooms in one cell".
- More rooms -> instance, "too many rooms for a cell"; a footprint too small -> instance, "no cell holds its rooms".
  An instance by the rule gets a model's footprint (at most `model_cells` square), as a delving's mouth does.
- Kept as today, the user's standing decisions: a small place drawn in its own cells at full size ("in place", "own
  cells": [small places in place]); a tower drawn as a tower; legend homes; hidden places; every space whose front way
  is taken from a CITY room (city rooms stay in the city: 90 spaces, e.g. the Prancing Pony, Inside Great Smials, the
  dungeons of Tharbad); and every space holding other spaces (a village is one miniature with its houses in it: Elven
  Village, Rushey, Between the Gates, A Landing, Dunlending Hut and 10 more would otherwise leave the map).
- `members` are a space's own rooms; a nested space's rooms are not counted in its parent.

## Acceptance

- Switch off: `tools/space_dump.gd --all/--walker/--nodes/--discovery --against` main and
  `tools/room_fingerprint.gd --against` main: 0 differences.
- Switch on: the dumps differ only in the spaces of the census
  ([display-rule-census.md](../../archive/space-model/display-rule-census.md)); arrows counted before and after.
- Captures of about 6 places before/after for the user's look; the switch is flipped only on the user's yes.

## Validation

Desktop (`ssh arch`), worktree ~/mume/mume3d-feat83-9, dumps in ~/mume/storage/tmp/feat83-step9/{base,off,on}
(`dumps.sh OUT [AGAINST]` there). Gate: `tools/remote_gate.sh feat83/9-display-rule --auto`.
tests/local_spaces_synthetic_smoke.gd checks the rule off (recorded only) and on (the hamlet of five rooms an instance,
the cottage of two a miniature, the tower a tower).

## Decisions and evidence

Census (2026-10-23, main cbad38a97 + 3587dd178): 226 of 1303 spaces change display with the switch on
([full list](../../archive/space-model/display-rule-census.md)); 31 of them are nested in another space:
- miniature -> instance: 108 (106 with 4 to 53 rooms, 1 too small: East Road in the Shire, 1 entered down). By family:
  cave 43, patch 25, house 23, tower 6, keep 4, compact 3, enclosed 2, space 2.
- instance -> miniature: 118 (111 beside their anchor, 7 entered up or down). By rooms: 1 room 70, 2 rooms 27,
  3 rooms 21. By family: cave 94, patch 9, house 9, enclosed 6.
- Areas most touched: the Road to Tharbad 22, the Northern Anduin Vale 19, the Ancient Broken Road 17, the Lorien
  Surroundings 14, the Misty Mountains 12, Eregion 11, the Ettenmoors 11 (20 with no area at the way in).
- Settled by a hand line: 27 spaces whose hand `display` differs from what the rule would say keep the hand's: as
  miniatures A Mill Yard, Bywater, White Square, Cobblestone Street, Dunlending Settlement, Ruined King's Road, A Steep
  Slope, the East Gate of Moria and 4 more; as instances Tidy Hobbit Hole, Cosy Smial, Troll Cave, Inside a Tree and 11
  more.

Proof (desktop, ~/mume/storage/tmp/feat83-step9/; base = main cbad38a97; repeated in m2/ on the merge 51c82c8c1 against
main 652b56159 with step 8: the same 226 spaces, the same 6 neighbours, the same numbers but nodes 159, discovery 150, rooms 45):
- Switch off (off/): space_dump --all, --walker, --nodes, --discovery 0 differences; room_fingerprint 0 of 3094.
- Switch on (on/): --all 954 differences, all in the 226 listed spaces plus 6 neighbours whose fit or label changed
  because a listed space freed or took cells (Rocky Cleft, Slate Tunnel, Under the Cliff, Deep Murky Mud: larger
  scale; Bottom of the Crack, Crop Storage: display_by only); no room outside them moves; stale, base_moved,
  warnings identical. walker 472, nodes 113, discovery 102, room_fingerprint 41 rooms (of 3069 built).
- Arrows (tools/arrow_census.gd): 304 -> 294. Removed 18 (A Dirty Livingroom 3, Hidden Orkish Outpost 3, A Large
  Hall 2, Inside the Farmstead 2, 2 more spaces, 6 in the world); added 8 (A Hobbit Hole 2545/2546 2, Whitewashed
  Kitchen 2, A Cramped Earth Tunnel 1, 3 in the world): the new miniatures whose rooms do not all touch.
  Crossings the window jumps: 2127 -> 2069.

Open questions for the user (the look decides them):
- Answered (the user, 2026-10-23: "Keep it as built: places of 1 to 3 rooms become miniatures."): one-room spaces too.
- Answered (the user, 2026-10-23: "depends on place. if it fits well, it may be a miniature"): a nested place of 4+ rooms
  stays a miniature where it fits its parent well, else an instance; the fit decides, not the room count.
  Then: "this is in general true, though 'fits well' is subjective and depends on situation on the map around": the
  rule is a default; borderline places go to the user's look, and a hand `display` settles each one.
- Built (feat92/nested-fit): a nested place of 4+ rooms that today's fit draws as a miniature stays one where it fits its
  parent well: `NESTED_WELL_SCALE` 0.5 (no room drawn under half its size; the fit's scale is what the free cells
  round its way in allow, so it falls where the parent's surroundings are crowded) and no storey fallen back to
  MMapper's offset (`fallbacks`); else an instance. 21 of the 25 such places stay miniatures; Forgotten Tunnel and
  Northern Entrance of the Last Homely Home (a storey fallen back), A Breezy Treehouse and A Large Hall (0.25) become
  instances. With it the switch changes 205 of 1303 spaces (118 to miniature, 87 to instance).
- Nested verdicts (`tools/display_rule_census.py --layout --arrows`, 32 nested places changed or kept for their fit):
  clear-miniature 23 (a miniature at 0.75 or more, or a one-room one at 0.4 or more, no arrows left, fewer than 3 more
  jumps), clear-instance 0, borderline 9: Spacious Tent (0.67), Stone-walled Corridor (0.67, 2 arrows stay), A
  Flooded Tunnel and Small Rocky Niche (0.22), A Gory Cave (0.44, 2 rooms), A Breezy Treehouse (10 more jumps), A
  Large Hall (2 arrows go, 3 more jumps), Forgotten Tunnel and Northern Entrance (a storey fallen back). The user's
  hand `display` settles each.
- 43 miniatures of 4+ rooms stay miniatures under the guards (towns, villages); the user may want some of them as
  instances by hand.
- The 8 new arrows (A Hobbit Hole, Whitewashed Kitchen, A Cramped Earth Tunnel): hand fixes after the look.

[small places in place]: the user, 2026-09-26: "The house actually IS two rooms place" (docs/current/map-layout.md).

- Hand round (feat92/hand-round, the user's decisions on the nine borderline places and two zones, 2026-10-23):
  `tools/place_by_hand/feat92_hand_round.json` writes display lines -- A Breezy Treehouse, A Flooded Tunnel, Small Rocky
  Niche, A Gory Cave instances; Spacious Tent, Stone-walled Corridor miniatures -- and the Northern Entrance of the Last
  Homely Home's `display: miniature` sits on its existing hand note (layout_hand.json). Two zones are one instance each:
  `space:end-of-a-corridor-halls` (End of a Corridor, 18 rooms: 596-598, 793-807, entered from 595 west; 797 north to
  17679 a one-way out) and `space:abandoned-dwarven-mine-deep` (Abandoned Dwarven Mine, 13 rooms: 545, 546, 746-756,
  entered from 543 south); the rules' End of a Corridor, A Large Hall, Abandoned Dwarven Mine and Forgotten Tunnel are
  rejected.
- The Spacious Tent (113436): the building that turned into a small house model in round 2's "after" pictures was the
  Spacious Tent itself; those pictures were taken on a stale checkout (3587dd178, without the fits-well exception).
- Cave rock (the user: pale grey-white lids; A Gory Cave a walled box): `rock_mass.gdshader` lays the land's mountain
  rock (Rock030, the store's mountain pack) over RockMass as grain and relief, a little darker than its vertex colour;
  a delving (`RectIndex.delving()`) gets the rock whatever its rooms' sky, not houses' masses. Changes every capped
  cave's material (35 in the nodes fixture) and caps A Captain's Corner.

- The way in at 595 (the user, 2026-10-23: "give the way in at 595 a clear entrance (a door into the hill or ruin)"):
  End of a Corridor's halls are `icon`/`kind` cave with their front Portal on the one cell west of 595 (31, -61), so
  PortalIcon draws a cave mouth (595 west is the stonedoor, a DOOR the map flags HIDDEN, so EntranceModels' cave door,
  a wooden door with a lantern, is not chosen; 596 a corridor of black rock out of a cliff-walled valley). The user:
  "give the doorway a visible door leaf (595 west is a door)": a hand `door_looks` {"west": "stone"} on 595
  (data/overlays/readings.json, curated) makes the mouth hold a shut leaf -- the dungeon kit's door leaf (gate-door.glb),
  lighter than the rock round it -- in place of the dark hole (PortalIcon.stone_door()). A hand line, not a rule of
  door names: one reached 8 other caves, most "doors" a stonecrack, marked stones or a huge stone block. Gone: the rooms' castle gate (dungeon-kit half walls -- the broken rock-wall strip
  -- an arch and two castle towers -- the thin pillar) and its 5 x 4 cell fit footprint's ground (the bare pale patch).

- The gaps round shut doors (the user, 2026-10-23, of the stone leaf at 595 and doors in general) are FIX.261.

- The user, 2026-10-24: "not realizable. There is no hard rule. We already had most covered and I was manually assigning things. This is it." The display is the hand's `display` where set, else the fit as before; the rule's switch and census go with FEAT.105's cleanup.
- 2026-10-24, FEAT.105 cleanup (branch feat105/no-old-way): the switch and the census are gone: DISPLAY_BY_ROOMS,
  DISPLAY_RULE_ENV (MUME3D_DISPLAY_RULE), rooms_rule(), `rooms_rule`/`rooms_rule_by`, MINIATURE_ROOMS, NESTED_WELL_SCALE and
  the BY_ROOMS_* words (tools/found_gd/layout/layout_placement.gd, storeys.gd), tools/display_rule_census.gd/.py and the synthetic test's
  check of the rule. The display is the hand's `display` where set, else the fit, exactly as with the switch off (the
  dumps equal). The hand round's lines and the two zones stay as data.

## Handoff / resume

Updated: 2026-10-23 (Europe)
Commit: branch feat92/595-door (see the hand-over note for the head)
Implemented: the hand round's lines, the two zones, the cave rock shader and the delving cap.
Validation: see the hand-over note (feat83-step9.md, "Round 3"). Proof m4 on the desktop.
Captures: ~/mume/storage/tmp/feat83-step9/round4/{before,after}/ on the desktop (before main rule off, after the branch
rule on): 9020, 113023, 595, 543, 113436.
Next action: none.
found.json's bake section (`found bake-input`, by its writer), then gate. MAPEDIT.89 (Beneath a Small Bridge) is the
hand-fix batch's.
Blockers / unverified: the look; the rock's grain is coarse on slanting faces; a pale smear on the land at the rock's
foot (the land's, not the rock's) remains.
