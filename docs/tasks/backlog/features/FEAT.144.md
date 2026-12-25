---
id: "FEAT.144"
kind: "feature"
status: "done"
priority: "P2"
area: "geometry/doors"
legacy_id: "FEAT.144"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.144 — Door and opening rules from the fixtures study: one door resolver, way props on sides, named openings, elven kit archways (T0-T3, T8)

## Triage 2026-10-29

Priority P2 -> P1 2026-10-29: "archways are very often wrong": the biggest visible wrongness class. (planner, indemma-knowledge proposals/plan-2026-10-29/TRIAGE.md section 4; not contradicted by critic-tickets).

## Goal and scope

Type: task. Depends on: none (T0 first). Linked from FEAT.126 (props) and FEAT.141 (exits, package 2).

The fixtures study's door group, the user's headline "archways are very often wrong". Each ticket refactors one rule
class: one resolver or guard, the old path deleted, a contract test. Details, code anchors and acceptance rooms:
`indemma-knowledge/proposals/fixtures-2026-10-28/tickets.md` (T0-T3, T8) and `FIXTURES.md` §2.1-2.5, 2.8.

| # | Item | Size |
|---|---|---|
| T0 | The study's dump labels doors with `door_look()` / `RoomDoors.made_of()`, as the client draws them; recount | S |
| T1 | One door resolver: `MapPresentation.door_look()` for every door side, indoors and out; frame follows the family; no stone default; delete the name-only path through `view.door_families` | L |
| T2 | Way props (archway, portcullis) are a side's look, never loose, never doubling a door | M |
| T3 | Named openings on every side, indoors too: a frame with no leaf where the words name an arch, portal or doorway | M |
| T8 | Elven kit archway exceptions | S |
| T9 | A gate look on a side with no border stands alone: give it something to stand in, and a gap to walk through (below, "Lone gates") | M |
| T10 | (D5 R2, the arch) An arch wherever the words name one, in the place's stone (the elven kit's in elven places, Q3); the walls either side are FEAT.67's (R2-walls) | M |
| T11 | (D5 R3) A corridor meets a different room through a doorless doorway (the kit's doorway, no leaf); rooms of one corridor stay open to each other | M |
| T12 | (D5 R4a) A tunnel ends at the built side's doorway (the hall's or house's kit doorway on the built face) | S |
| T13 | (D5 R5, the front) A cave mouth is always in something: hung in the face where there is one (the cut itself is the landform field's phase 3), on flat ground a hole going down with a rocky rim; never a boulder heap with a black disc, never a doorway on a face (the Portal front, FEAT.108) | M |
| T14 | (D5 R6) A place with no model of its own takes its look from its words (a hollow in a tree, a hedge gap); only the track where the words give nothing; never a bare door frame | M |

T1 is the same work as FEAT.114 and exits package 2 (FEAT.141): one worker, one branch. T1-T3 touch the same files
(`map_presentation.gd`, `room_doors.gd`, `cave_kit.gd`, `room_props.gd`): one worker at a time.

Door names: the door-names study (`indemma-knowledge/proposals/door-names-2026-10-28/`, finished, see Decisions);
T1's name step reads the proposed `data/overlays/door_names_pandora.json` layer.

## Acceptance

As in `tickets.md` per item: rule tests on synthetic rooms (`doors_smoke`, `outdoor_doors_smoke`, `props_smoke`,
`way_kit_smoke` or a new `named_openings_smoke`, `wall_kits_smoke`), and the contract that every door leaf goes
through `door_look()` (source scan in `architecture_smoke`). Map-wide counts are for checking after, not assertions.

## Validation

The named smokes; `tools/quick_gate.sh` once per landing; the dump's before/after counts.

## What's left (2026-11-09)

Only these open pieces remain; everything else of this record has landed:
- FEAT.217: the bake decides each door's look, the game only its state (bake half done by P2.2, client half on feat/217-client;
  one package, one edge + side bake).
- FEAT.210: small rooms and miniature villages take their sides from the bake (S3.4 step E).
- FEAT.211: 92 open ways between two open-land stone faces get no kit record from side_compose.
- FIX.417: wide rooms' frame walls stand off the shared stretch (114 edges).
- FIX.418: the Ost-in-Edhil falls frames have no water or pit floor.
- FIX.420: Rocky Crag 1618/1619 draws a flat plate.
- FIX.424: a growth way's gap has no bake growth either side (1552 east).
- FIX.425: a cave entered from water shows no entrance (a mouth at the water's edge, after FEAT.217).

## Decisions and evidence

- 2026-11-08, the user's D5 answers (`storage-notes/discussions/ENTRANCE-RULES-2026-11-08.md`, top section; FROM-LAPTOP "D5 entrance rules"): T10-T14 above, owner the openings
  (follow-up) session; D4 (a found secret is a natural door with a leaf of the surround's stuff, invisible until found, never a built
  frame on a natural face) goes in T1b-2. The side pieces' share (R1 hedge/wood paths, R2's walls either side of an arch, R4b a
  tunnel's narrowing into a cavern, R7 a lone gate's enclosure run on) is FEAT.67's, agreed with the P2.2 developer the same day. R5's
  cut in a face and secret notches in rock are the landform field's phase 3 (the coordinator's track; storage-notes/landforms-review-2026-11-08/PLAN.md).

- 2026-11-08, T11+T12 (branch feat/144-t11-t12-doorways): the rule lives in `MapBuildings.doorless_wall()` (what `boundary()` already asks for a
  way with no door): two inside rooms (`built_inside()`: the map's INDOORS terrain, or a roofed building, never a street under a roof)
  that are different rooms (under rock only where one is named a corridor; a room named a cave, cavern, pit, lair... is rock, not built, though the map calls it INDOORS) get the wall of stone with the way as its opening, no leaf; and a tunnel or cavern against a built inside gets
  the same wall, so the tunnel ends at the built side's doorway. "One corridor" (`one_space()`), which stays open: the same hall name
  (`hall_name()`), or the last word of both names the same corridor noun (corridor, passage, passageway, hallway, gallery)
  and the same area. "End of a Corridor" and "Dark Hallway" are a corridor and the room it meets. Tunnel to tunnel or cavern, and a
  cavern's narrowing to a mouth, stay as they were (FEAT.67 S3.3 C). The doorway's own shape is the wall kit's (an open `gate_open` in the
  elven kits, a bare gap in the others); sides the bake draws are not touched here. Rules: `tests/doorways_smoke.gd`.

The user, 2026-10-28:
- **Q2**, "open doorway" or "passage" in the words on an exit with a DOOR flag: "i guess a door". So T1 keeps the leaf
  (the game can close it); "open doorway" does not give a frame with no leaf.
- **Q3**, the elven kit's archway on every open exit (T8): "in the cities probably on every, outside where there is an
  exit, secret or not (secrets are special anyways)". So: inside elven cities, `gate_open` on every open way (as
  MAPEDIT.15); outside the cities, only where there is an exit, secret or not, with secrets drawn by their own rules
  (FEAT.141 package 6). The study's water and "open side" exceptions still apply.
- D1 (FEAT.141): an openly named hidden door, once found, is drawn by its exit's nature.

- 2026-10-28, the door-names study (`mume3d-knowledge/proposals/door-names-2026-10-28/README.md`; rows in
  `names.tsv`, families in `families.md`):
  - MMapper has 1,714 door names (683 distinct), all on DOOR exits, and the client already reads them
    (`MapCatalogue` `door_name`, `MapPresentation.door_name()`, `RoomDoors.door_called()`, `door_family()` /
    `door_look()`). Doors look guessed because most have no name, not because names are dropped.
  - Only 2.4 % of the doors plain on both sides have a name (49 of 2,013); secret doors have one 66 % of the time.
  - Pandora adds only 16 new names (pit, door, rock, tangle, postern, stair, rubble, bushes, stonejar) and has 23
    disagreements, which go to review and are never applied. Proposed layer: `data/overlays/door_names_pandora.json`.
  - So ordinary doors' names must come from elsewhere: the game's door messages recorded during play, or the room
    text ("a heavy stone door") through an exit-words reading. That is what D8's exit-words reading (FEAT.141,
    package 0c) would be for.

## Lone gates (T9, the user, 2026-10-29)

Seen in the exits package 2 acceptance shots (feat/exits-pkg2-door-once, 19b0f64), 11015 north (Among the Hedgerow,
`space:among-the-hedgerow`, front 10972 south -> 11015): the north side has no border, the trees run only along the east
and west sides, and the door's look stands in the middle of the open side as a lone heap of boulders and standing stones,
with no gap to walk through, for a door called "marblegate". The old door frame stood alone there too. The user: "This
looks like a lone rock, there is nothing left and right of it", and, asked how to fix it: "Yes, please fix. As you prefer".

The choice (made by the agent as asked, 2026-10-29), both parts:
- A named gate on a side with no border is a freestanding gate with a clear walkable gap: two posts or a stone arch, in
  the material its name gives (a "marblegate" a pale dressed-stone arch with its leaf; MATERIAL_DOOR names are built,
  never rock). Never boulders, which read as a blocked way.
- Where a built look (a gate, a fence gate, an arch) goes on a side with no border, short runs of the matching wall or
  fence go out from both posts (about a cell's quarter each side, the ends wandering off in the open), so the gate sits
  in something.
- First find why 11015 north drew rock for "marblegate" (door_family() gives "" for a MATERIAL_DOOR; check EdgeWays.door_named()
  and the other face's name, and the enclosed space's border rules), and fix that cause, not the picture.

Acceptance: 11015 north eyes/orbit show a pale arch with short wall stubs either side and a visible way through; a census
of door looks on sides with no border over the map (count, before/after) and a capture of three more; a rule test on a
synthetic room (a MATERIAL_DOOR gate on an open side builds a frame, a gap and two stubs). The other 52 rooms of package 2
checked for the same case.

### Done 2026-10-29 (feat/exits-pkg2-door-once, with the review of package 2's shots)

Causes and the rule that removes each (tests/outdoor_doors_smoke.gd, rooms 170-201, rules not rooms):
- **11015 north, rock for "marblegate".** EdgeWays.door_named() kept the lower room's name, 10972's "underhill", because
  says_made() reads "hill" in it as a family of rock; door_look() then read it as a hole ("ground"), drawn as rock in open
  hills. Rule: a name of the door's material (MapPresentation.material_door()) wins over the other face's name whatever that
  says. A gate of stone (stone_door(): stone, marble, granite) is dressed stone, never a timber fence gate (built_look()).
- **Lone gate (T9).** A free door (RoomSides.lone_door(): no border on the side) whose edge's name is a gate of stone is built
  as the masonry's doorway arch at the door's slot with a half wall either side and nothing else along the side
  (RoomSides.free_gate(), CaveKit.free_gate_segments(), MapRoomView.build_cave_boundary(free_at)), no corner posts, marble
  pale (dress_free_gate()); its leaf the kit's stone leaf in the arch. The wall stubs end square; no wandering ends yet.
- **97154 south, grass in the arch.** The look came from the outdoor face's "oldbark" (growth); in the hall's stone wall
  made_on() gave the family, growth, and hang_arch_leaf() squeezed a clump of the land's plants into the dressed arch.
  Rule: in a wall (RoomDoors.dressed_side()) a door of growth is the wall's own built door, cut branches aside (MAPEDIT.133).
- **119183 west, a brown slab with bulging sides.** "mouldstone" (rock) from 119184's face; the side under rock turned "rock"
  (local_boundary(), TUNNEL), so made_of() did not count the dwarven kit's wall as a wall and squeezed a boulder into the
  kit's doorway. Rule: dressed_side() is dressed stone or a wall kit standing as rock; there a door of rock is the wall's own
  door with a stone leaf, seen (D1), unless its name is one of a piece of wall (door_wall(): flush, as before). In a cave's
  own rock it stays a boulder in the arch. leaf_family() reads the edge's name, not the face's own. hang_slab_leaf() uses the
  side's wall kit's wall.
- **115198 south**: no change to see; the window shows the same deadbark growth before and after.

Counts (a probe over every room with a door, adra-2026-09-20, against package 2's rules): material name over the other
face's 4 faces (10972/11015, 112785/113024), lone stone gate 1 (11015), growth in a wall 84 faces, rock in a dressed wall 99
faces. Of package 2's 53 changed rooms: 2, 1, 2 (97154, 11308), 6. Captures: storage/captures/exits-pkg2-r2/.

## Exit-words reading (2026-10-29)

indemma-knowledge/proposals/exit-words-2026-10-28/: 4,492 edges read from both rooms' texts (98% of door edges, plus
1,637 opening-word edges). A hand check of 30 rows found 0 wrong and 3 partly right.

The draft layer door_words_draft.json has 3,857 entries over 3,348 rooms, keyed like the Pandora layer. Its review
list holds 111 disagreements with MMapper's names; MMapper wins until someone looks.

About 450 doors would change look:
- 271 gain a material (wood 156, metal 98);
- 178 change family;
- 133 Portal front doors get a word for their leaf.

530 plain doors stay unnamed in both texts.

New families needed: a leaf by material, lattice (grate, portcullis), double, ruined, hide flap, round hobbit door,
indoor holes, squeeze cracks.

Rules it suggests:
- street or field into indoors is a door in the front wall (143 of 190);
- one-sided naming in 79% of cases, so both sides share the record;
- a vertical exit is a hole unless a trapdoor or hatch is named;
- secret doors in open country are growth (74 of 125).

T1's single door resolver reads it, via door_look() and made_of() until EdgeWay (FEAT.142) lands.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: docs/tickets-studies-1028 (this record)
Implemented: nothing
Validation: none
Next action: T0
Blockers / unverified: none (door-names study finished 2026-10-28)
Proposed TODO / changelog text: none

## The user on archways (2026-11-01)

- The room descriptions usually say where the archway is: "an archway to the <direction>", and at least twice in
  words a wall with an arch and a passage. So a loose arch with no side is a reading miss first, not a lack of data:
  check the 53 loose-arch rooms' descriptions for the direction before any guessing heuristic.
- Some "archways" are a canopy of trees over the way (west of Bree, a bit north of where the Old East Road meets the
  Greenway): a grown tree arch over the way (FEAT.143), not a built arch.

## T1a note (2026-11-08, branch feat/144-t1a-one-resolver)

- The three draw paths that called `door_family(name)` read the edge's door now (`EdgeWays.family_on()` / `family_between()`,
  up and down included): a way's doorway leaf (way_openings), a way's lid (room_exits `hang_lid`), a cave mouth's shut leaf
  (cave_mouth `leaf_of`); so does `ModelFooting.inset_leaf_of`. Contract: `edge_ways_smoke` source scan (the existing door scan), 0 outside
  MapPresentation and EdgeWays.
- The stone default after the merge in `MapPresentation._boundary_body` is gone: it changed 2 sides map-wide (7430 north, 7457
  south, a hand's "none" with a hidden door; they stay open). It was NOT what makes room 126's door a stone arch.
- Open (a design choice, T1b): 126's arch is the kit doorway of a built side (`local_boundary()` gives every door in a built wall
  kind "stone"; the timber look of the wall is a layer over it, `MaterialRule.wall_look`). A timber front needs a timber
  doorway/frame (assets/wallkits/timber/gate is the gate's only), or the plank-door path (`RoomSides.plank_door`), which drops
  the look's wall pieces (tried, worse). Test (a) of T1 (Small Hut) is not added until that is decided.
  Answered by T1b-1 below (the coordinator, 2026-11-08: option 1, the timber kit's doorway).

## T1b-1 note (2026-11-08, timber doorway)

A door in a wall of timber look (logs, planks) hangs the timber kit's pair of plank leaves (`timber/gate-leaf`, in the timber
frame `timber/gate`) instead of the dungeon kit's leaf in its stone arch: `WallKitRule.LOOK_LEAVES["timber"]` has `plain`,
so `look_leaf()` answers for a door with no name or a name that says no stone or metal (`RoomDoors.hang_arch_leaf()` asks
`look_leaf()`; the wall's look is this room's, else the room across's). A name keeps what it says: gate, curtain, stonedoor,
irongate. Hidden doors are untouched. No new boundary kind. Probe on the map: 511 timber-look door faces, 505 change
(all but the `gate` ones). Rule test: `tests/timber_doorway_smoke.gd`. Pictures: storage/feat144-t1b1/{before,after}.

## T1b-2 note (2026-11-08, words in built rooms, D4 secrets)

(A) `MapPresentation.door_look()`: a door with NO name, under a roof, under rock or in a town (either room built), takes its look from
the way's words before the land or the kit: `RoomFacts.words_look()` reads the clause of either room that names this side and no other
(word lists `BARS_WAY_WORDS`, `CLOTH_WAY_WORDS`, `SLAB_WAY_WORDS`): "barred" (the mannish iron-gate leaf in the doorway,
`RoomDoors.bars_leaf()`), "cloth" (a flush hanging, no arch), "rock" (a rock leaf, a cavern's side stays rock). A hand's `door_looks`
and any name still win; `portcullis` is left to T2's props. (B) D4: a HIDDEN door nothing names is a flush leaf of a built wall
(`RoomDoors.leaf_family()` "wall": no arch, also in a timber wall) and a door of rock between tunnel or cavern rooms
(`RoomFacts.hidden_look()`: the cave's rock and its boulder, not the dungeon's masonry arch). Hedge and open-hill secrets were already
growth and rock. Not done: the cave kit's own rock gate piece still frames a boulder in cave rock (secret notches in rock are the
landform field's phase 3); the bake's found state (SideDraw, P2.2). Probe on the map (nameless DOOR faces): words change 87
(barred 24, rock 35, cloth 28); hidden silent 787 faces in built-wall rooms go flush, 139 tunnel/cavern faces go rock.
Tests: `tests/door_words_smoke.gd`; `tests/doors_smoke.gd` measures the worked kit doorway on a plain door now. Pictures:
storage/feat144-t1b2/{before,after}.

## T10 note (2026-11-08, an arch wherever the words name one)

(1) Way kind: `EdgeWays.record()` gives an open way (no door, no doorway prop, not water) the way_kind "arch", or "gateway" where the
words say gateway, from `RoomFacts.arch_word()`: the clause of either room that names this side and no other (as `words_look()` reads
one), word lists in the code (`ARCH_WORDS`, `RUIN_ARCH_WORDS`; no vocab key, no props bake), minus words put elsewhere or only seen from
here (`opening_away`, `opening_far`). A door keeps "door"; its doorway arch is the door rules'. The bake's `ENTRANCES` and P2.2's R2-walls
read it. (2) The piece: `RoomArches.stand()` (called once from `RoomSides.build_side()` for an opening with no door) stands in the opening
the elven kit's `gate_open` (a side in the elven kit or an elven room), the dwarven ruined doorway (`gate-ruined`) where the clause says
ruin/broken/fallen, else the doorway of the side's worked kit (mannish `gate`) or the dungeon kit's `gate`, at its own size (its clear
2.7 wide against the bake's archway entrance 2.8): no non-elven arch model exists, none made. Not stood where the side already has a
doorway (`Mouth`/`DoorArch`, the elven open archway) or where the bake draws a kit doorway piece in the way (`kit_way()` other than "-",
the bare gap, where the arch stands); not on a portal. No walls here: free-standing arches wait for P2.2's R2-walls. Tests:
`tests/arches_smoke.gd`. Probe `tools/arches_probe.gd` on the map (clause reading): 49 ways have a worded arch on their own side, 45 of
them were already arch by a doorway prop; 4 open ways become arch (all client-drawn; 0 gateway), 7 door, 7 portal, 2 hidden and 1
ford keep their kind. The situations table's 175 counted any sentence with an arch word and the direction, including a neighbour's
arch (1685's "north through a small arch" is not 1684's side); 1684 north is therefore not an arch edge. `town_sides_smoke`'s lid check
shows 9 floating lids in this worktree against 2 on a fresh origin/main worktree, with every T10 behaviour switched off: not T10's.
Pictures skipped (one set at the end of T10/T13/T14).

### T13 note (cave mouths always in something)

Face rule reused, not new: a cave front in rising land is `CaveMouth.natural()`'s overhang model (`rises()`), and `ModelFooting.inset()`
rebuilds the icon as a recess in the face wherever the land has a wall behind it (`wall_foot()`), clearing the icon's pieces. Both are
judged by elevation only; the words (cliff, hillside) are read by the entrance census alone, so a cave worded "in a cliff" on flat
land still gets the hole (census flag "cliff-free" stays the landform field's, phase 3). On flat ground `PortalIcon`'s "cave" shape now
calls `CaveHole.build()` (new, `src/runtime/rooms/cave_hole.gd`) in place of the old boulder heap and upright black disc, whose hole
branch in `build_cave_mouth()` is deleted (the cave_door look keeps its rock). The hole: a dark funnel (double-sided) under the floor,
a ring of 10 boulders (`boulder_round_a/b/c`) and an outer row of 6 smaller, four flat stones (`rock_small_flat`) as the track from
the footprint's front to the rim, and where a hand says a stone door, a slab (`rock_small_flat`) pushed half over the hole. Existing
pieces only. Limit: a model cannot cut the land, so the funnel is shallow (a deeper one made entrances_smoke's front-over-base check
red) and from eye height the ring reads as a low cairn round a dark gap; from above, a hole with a rocky rim. A true pit needs a cut
in the land (the landform field) or a model. Tests: `tests/cave_mouths_smoke.gd`. Map probe: 258 cave fronts = 52 overhang model
in a face, 33 another model or a stair, 169 with no model, of which 5 set in a face by the land (inset) and 164 the rimmed hole.

### T14 note (a place with no model takes its look from its words, never a bare door frame)

Where the frame was: not PortalIcon. A way into a space the bake frames as a "portal" entrance (`bake/side_compose.py` ENTRANCES) gets two
posts and a lintel (`bake/side_pieces.py` `frame_pieces()`, roles "frame" and "lintel"); SideDraw drew them whether or not anything stood
in the opening. 1891 north into At the Base of a Large Tree (a hand miniature, no model, rooms' icon "house") showed just that. 58 portal
entrances are drawn on the map, all into miniatures (the portal-display places keep their own PortalIcon). Now `SidePieces.bare_frame()`
(per edge `bare`, from the header's entrance type "portal") makes SideDraw skip those pieces: no bake run, the bin is as it was; the next
bake can stop laying them. What stands instead is `PlaceFronts` (`src/runtime/rooms/place_fronts.gd`, called from `RoomSides.build_side()`
beside T10's arch): for the main way of a miniature with no `model`, no hand icon, not a rule's path or its rules' own icon, the words of the
front room and the place's first room (names and descriptions, word lists in the code, after `tools/entrance_census.py`'s clue classes) pick:
hollow ("a hollow/hole in the tree", a tree word with a hole word: the forest's roots mouth, PortalIcon variant "roots"); gap ("a gap in the
hedge", "through the bushes": the thicket gap, variant "thicket"); "a path into the wood": the track only; else on open ground (the first
room not built or dug) a building word draws that PortalIcon shape (tower, gate, cave, hut, house, door); the words give nothing: nothing
but the way's track, as open ground into a place. Built places keep their own walls and show no building beside them. The frame is deleted,
not a fallback; no new model. Probe `tools/place_fronts_probe.gd` on the map: 58 frames not drawn, 1 becomes a word look (1891 north, a
hollow), 57 become nothing (rule-icon places and paths, or words with nothing). Tests: `tests/place_fronts_smoke.gd` (words, made-up places,
the bare-frame rule, no Frame/Lintel/Jamb piece in any built look, the map count). Model wishes: a true hollow in a trunk (an opening cut in
the tree's own model) and a parted hedge from the growth set at a single way; both stand as the roots mouth and thicket gap today. Words
list: "hole" with any tree word is a hollow, so a hole under a tree reads as one (2202's own "small hole going down"). Picture:
storage/feat144-t14-check/{before,after}/tree.png (1891 north: the frame gone, the roots mouth between the trees).

T10 follow-up (2026-11-08, review): an arch the words make of wood ("a carved, wooden arch") is the timber kit's frame
(`RoomFacts.arch_reading()` "wood", `RoomArches.TIMBER_FILE`), whatever the place's stone; a ruin still wins. Seen in the gallery:
563 Grazing Fields south ("a carved, wooden arch") is one of the 45 ways already arched by a doorway PROP (the props layer), and
that prop stands as dark stone whatever the words say: the prop's material ignores the words (props layer, FEAT.126; not T10's
piece). Pictures: storage/feat144-gallery/{before,after}/.

### T2 note (2026-11-08, way props are a side's look; with FIX.413)

Where they stood: `MapProps.build()` stood an `archway@side` / `portcullis@side` item of the props layer (FEAT.126; `RoomProps.DOORWAY_KINDS`
with a side) in the room as a prop (the portal slot; a portcullis as a wall prop), whatever the side drew, in the kind's stone whatever its words
said. Now `RoomProps.side_owned()` items are skipped there (the old path and `GROWTH_ARCH` deleted) and `RoomArches.stand()` draws the side's own:
the reading is `RoomFacts.way_reading()` = `arch_reading()` of the words, else the prop's closed fields (state ruined/broken = ruin, make timber
or living_wood = wood); the choice is T10's (`choice()`: ruin, timber frame, elven gate_open, the side's kit doorway or the dungeon `gate`), so
563 south is the timber frame. A portcullis is the same arch with the barred leaf (`RoomDoors.bars_leaf()`) raised in its top (`hang_bars()`);
with a door, `RoomFacts.words_look()` gives a nameless door the "barred" look when the layer names a portcullis there (no second prop, no arch).
Growth: an arch in a barrier of growth (not wood, ruin or bars) is the green arch (`ObjectBridges.build_growth_arch()`), now from RoomArches.
New rules: one arch per edge (`RoomArches.owns()`: the lowest-numbered room stands it), none where the bake framed an entrance piece
(`entrance_of()`), none with a door leaf, a kit doorway (`kit_way()`, `standing()`) or a portal. Fix to T10's reading: `ARCH_WORDS` missed "a carved,
wooden arch" (comma), so 563's own words never read as an arch; they do now. The props layer is unchanged (no props bake). Tests:
`tests/arches_smoke.gd` (archway prop: one arch, no loose prop; wooden: timber; portcullis open: arch with bars, with a door: barred look, no
second prop; door and arch words: no extra arch). Probe `tools/way_props_probe.gd` on the map: 608 archway ways stood loose (in the prop
builder) now are the side's arch (before the stand rules above), 3 portcullis ways the arch with raised bars, 1 way with a door keeps the
door's doorway; 0 portcullis ways have a door. Check picture: storage/feat144-t2-check/arch.png (563 south: one timber frame in the opening).

### T3 note (2026-11-08, named openings on every side, indoors too)

Mostly done before: T10's arch (`RoomArches`, `RoomFacts.arch_reading()`: arches and gateways on any side, indoors too), T11's doorless doorway
(`MapBuildings.doorless_wall()`: two built inside rooms that are different rooms) and T2's way props. What was left: `MapPresentation.named_wall()`
returned "" whenever either room was indoors or under rock, so a doorway the words put on a side stayed a bare gap where T11 does not ask (rooms of
one hall or corridor, caves and tunnels, a hall against a cave). Now one path: the early return is gone; indoors the same clause rules apply (this side
only, FIX.65's `opening_away` and `opening_far` vetoes), the wall is the room's closed kind (`closed_kind()`: stone, rock in a cave), the side is `named`
(never half-wide), and the kit's own doorway piece stands in it with no leaf. Indoors a bare "gate" is a thing in the room (a rusty iron gate, the
east gate of Khazad-dum seen from a tunnel), not a way: `INDOOR_NOT_OPENINGS` in the code. Doorway, doorways, gateway, archway and wicket count.
Rules: `tests/named_openings_smoke.gd` (made-up rooms: a doorway in a hall of one name, in a cavern, a wicket; a gate, a far doorway, a doorway on
another side, a door and a bare hall stay as they were; both rooms draw the same side). Probe `tools/openings_probe.gd` on the map: of 43 ways with
no door whose words name an opening on their side indoors or under rock and which drew no wall, 39 now do (22 open ways, 15 that T10 reads as arch
(the arch now stands in a wall instead of floating in a hall), 2 fords), 4 stay bare (a bare gate). Fords: 5128 and 37928 now show a doorway over the
ford; if that reads wrong, exclude water ways here.

### T8 note (2026-11-08, the elven kit's archway exceptions; the user's Q3)

Today's code gave `gate_open` to every open way (no door, no mouth, not half-wide, no climb gap) of a side wearing an elven kit
(`MapRoomView.build_cave_boundary()`, `open_arch_kit()`); it already stopped at doors (a secret door is a door: its natural leaf or the
wall's flush leaf, D4), and elven kits are worn by built rooms only (a natural elven wood has none), so "outside the cities" was already
"only where the room is built". What differed from Q3 and the study: the archway stood over water, over a side the words call open or railed,
and over a flush secret leaf (a hidden door nothing names is the wall's own, `plain`, so `door` reached the builder false and a frame was hung
over it). Now `RoomArches.elven_wanted()` answers once for the builder: none where either room is water (WATER, SHALLOW, RAPIDS, UNDERWATER), none
where the clause of either room that names this side alone says "open to/onto/air/side/edge", a rail, railing, balustrade, parapet or
"unwalled" (word list in the code), none on a side with a door; and outside a city (neither room terrain CITY) only where an exit of either
room is on the side, so a side the land alone opened keeps the kit's plain gap. Inside a city every open way keeps it (MAPEDIT.15). Rules:
`tests/elven_ways_smoke.gd` (city street and house, two plain elven rooms, river, shallows, "open to the sea, with no rail", another side's
openness, a hidden door, no exit). No map count: the rule is on the builder, not a bake.

### T14 follow-up note (2026-11-08, the bare frame at 1891 north is the bake's catch-all, not a client builder)

Found by naming nodes in the capture (`--dump-near` over the way): no `MapRoomView` piece frames 1891 north (its side group holds only PlaceFronts' roots
mouth, `Portal_thicket`); the two short tan posts are `SideDraw` pieces (`Side_post`, 3 units apart) of the bake's side_pieces.bin. `world_capture
--hide=bake` leaves them (SideDraw's nodes stay visible after it: the user's check was right that they stay, wrong about whose they are), and
`--hide=spaces` never touched them. The cause is in `bake/side_frame.frame_pieces()`: after `FRAMED` lost "portal" (FEAT.67, 02d030642) the type fell
to the last `else: posts(1.2)`, a catch-all that laid two short posts at any entrance type no branch names, which is only "portal" (the other types
in side_compose ENTRANCES all have a branch). The class is removed at the source: an entrance type with no rule lays nothing. Rule test
`tests/test_side_frame.py` (`NoBareFrame`: a portal lays no piece in any of nine courses' families; every other type that lays a piece is one with a
frame rule). No bake run here: the stored side_pieces.bin still holds the posts until the landing's bake lays it again; `tools/place_fronts_probe.gd`:
58 ways into spaces lose them (1 stands a hollow, 57 nothing or the track). Check picture storage/feat144-t3-check/tree-1891-north.png was taken with
a throwaway client skip of those posts (not committed): the posts are gone and the roots mouth and the track stand between the trees; one long plank
over the opening stays (it is not a frame piece of the portal edge: probably the oak's own branch).

### Final chain notes (2026-11-08; pictures predate the bake: storage/feat144-final-check/)

- **T3 follow-up, fords.** One water rule: `SideWater.wet()` (WET: WATER, SHALLOW, RAPIDS, UNDERWATER) is asked by `named_wall()` (no named
  doorway where either room of the side is water) and by `RoomArches.elven_wanted()`; the arch's own list is deleted. Test: `tests/named_openings_smoke.gd`
  (a ford case). The two fords of the T3 probe (5128, 37928) draw no doorway now.
- **Legend home front (FEAT.141 package 8, D5).** What was already there: a legend home (`display` "legendhome", `LayoutPlacement.door_only()`) is a door
  in its street's wall (or a garden's gate in a hedge) plus the town's roofed house in a free cell; the user's 2026-10-18 rule is "just a door", kept. Added
  as a rule in `MapPresentation.local_boundary()`: `LegendHomeWay.is_doorway()` makes the way in an open doorway with the kit's frame and no leaf (`named`) where the
  exit has no DOOR and the words of the street's room on that side, or of the home's first room towards the street, name a gate, gateway, doorway or archway
  (`named_opening()`); a way with a DOOR, or with words that say nothing, stays the door. HIDDEN: `LegendHomeWay.back_door()` strips HIDDEN from the home's
  front door seen from inside when the way in is not secret (the census readers' 10 of 60); a secret way in stays secret (D4). Tests: `tests/legend_home_smoke.gd`.
  NOT done, needs data: PlaceFronts is for miniatures and was not touched (legend homes are door-only, no outside model, `wants()` excludes them). The four homes
  `tools/special_places.py` LEGEND_HOMES names (Risneth's Chamber, Small but Elegant Home, The Rests of Argonbar, Fantasy's Xanadu) are still not `legendhome` in
  the layout (12917 west still shows the boulder cave hole, see storage/feat144-final-check/ capture1): they need a `display: legendhome` hand entry or a
  rule reading that list as data. A gap named without a wall word ("a small gap provides access") is not read by `named_opening()`. Picture:
  legend-home.png (104156 east: the home's door in the elven pavilion).
- **Portal leaf sizing (FEAT.108 A).** `CaveKit.leaf_fit()`: the one rule for the shared stone leaf in an opening (exact width and height, centred, on the
  floor); the cave mouth's shut leaf (`CaveMouth.shut()`) and the inset's stone leaf (`PortalIcon.inset_leaf()`) both ask it. Test: `tests/cave_mouths_smoke.gd`
  (`leaves_fit()`). Picture: portal-leaf-inset.png (a throwaway render of an inset with its stone leaf, no map).
- **D3 (c), the ramp.** `CaveHole.ramp_wanted()`: the way's words (outside room and the cave's first room) match `CaveHole.DOWN_INTO` (a code constant, like PlaceFronts' lists; a room_words.json key would stale the props layer:
  crawl, climb, squeeze, scramble, slide, slip, wriggle + "down into") and the solve's heights (`land.elevation`) hold less than `DROP_ENOUGH` (0.5) between them;
  then `CaveHole.build_ramp()` lays one short slope (0.75 over 2.6) into the hole and the ring opens where it comes in. Test: `tests/cave_mouths_smoke.gd`
  (`ramp_rule()`). Limits: no cave front on today's map has the words "crawl down into" itself, the kin ("climb down into") appears in rooms that are no cave
  front, so the ramp rarely draws today; and a model cannot cut the land (T13's limit), so the slope lies at the land's level and under it, visible only where
  the land falls toward the hole: crawl-down-ramp.png shows the open ring, not the slope. The visible ramp waits for the landform field's cut.

## Update 2026-11-13 (ThinkPad worker, tickets from the user walk)

State (frontmatter stays open, not done): the entrance epic reads finished but most of it sits on unlanded branches (user walk 2026-11-13; S9). Unlanded as of 2026-11-13: feat/224-entrances-joint 8f5a23949 (not on remote; TW11 mines with no mouth about 65 caves, RC3 hidden door keeps its named gate/door look, TW15 every drawn doorway gets a door (42 with none), TW16 side bake walls up a hidden door's gap (6187), mouth tones 120256); Rough Cavern feat/224-rough-cavern 8b8f27bd3 (rock spire + iron gate); RC4 fallbacks place a piece instead of refusing it (553 Inside a Tree TW10, building_fronts inside fallback ratchet 26 -> 24); TW14 size words ignored; TW13 cave mouth leaf never opens; TW6 (86, a 20 m doorway), TW7 120307, TW8 120663, TW9 120826, the 648 slab; doors under the land (120965, 111371); TW1c (87 tower gap); TW12 (709 hut drawn as a stone enclosure). Record branch plus landed SHA per item; an item is done only when its SHA is on main. New related tickets: FIX.483 (slab door class), FIX.485 (portal arch), FEAT.274-FEAT.276.

## Refresh 2026-12-22

Restriction since 2026-12-17: ADR 0427, never a single archway anywhere. The free-standing arches in T2 and T8 and the line "free-standing arches wait for P2.2" are void; an arch needs wall on both sides.

## Merged from FEAT.114 (2026-12-25)

FEAT.114 is this ticket's T1 and is closed into it. What it held beyond T1: leaves for open-to-roofed and open-to-underground doors (its item 6). Its item 2 is gone from main (its 2026-12-22 refresh). FEAT.141 package 2 is the same work.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
