---
id: "FIX.798"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Compare the named terrain, tree stands and paths against the room descriptions and hand work"}
topic_plan: "self"
fast_check: "Run tests/test_cover_stage.py and active_area_smoke for tree readings and placement"
deep_check: "Verify the package bake at forest, sparse and mountain sites and check paths, heights and ground cover"
implementers: ["01a292b2-0eca-72e1-9cbb-d44fd12c82a0", "01a292c6-c934-7aa3-b948-b9415db90fe7", "Caves"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.798 — Land and growth follow the room's words: every read land word is an ask the bake meets or lists (root cause 2026-12-02)
kind: fix
priority: P1 (proposal). It is the class behind FIX.499 (open since 2026-11-14, P1) and about 35 open map edits.
Supersedes: FIX.499 (fold it in; its acceptance is step 3 here).
Notes: findings/terrain.md (evidence, censuses, rooms). main at 2ee3a12a3, world of 2026-12-02.

## Problem

The room's words about land and growth are read, quoted, checked and stored (lc-3: `form`, `sides`, `trees`, cover accents,
name facts). But the two things that decide what the player sees do not take them as inputs:

1. **Heights.** `bake/landform_field.py:hill_lifts()` lifts a hill member only where it has a CLOSED side to non-hill land.
   A summit gets no height from being a summit. 116754 "Isolated Rocky Hill" (hilltop 0.7, one-member hill, sides walk/smooth/open)
   has `landform: crown, hill_lift: 0.0` and stands 11.5 under its north neighbour's 12.8. 112047 "Forested Mountain Peak" stands
   28.8 under its west neighbour's 29.2. On main's world 718 of 1490 summits are not even 0.5 over every room round their hill.
2. **Cliffs.** `bake/closed_sides.py:keep_fact_words()` turns a word cliff into the side's letter (C) and `fact_words`; the step
   between the rooms comes from a solve where a cliff without a number asks nothing, and a `face` edge counts only inside a hill
   body. 175 of 1174 word-cliff sides with a room across stand under 2.3 units, 85 under 1.0 (248 west: "cliff", 0.34, letter F).
   The room record read "Drawn" off the letter (`heights.json:sides` "C/R"), so the panel said DRAWN CLIFF NORTH over a bank
   (MAPEDIT.652).
3. **Growth.** `src/runtime/rooms/terrain_dressing.gd:build_details()` plants by `match terrain`; the count is
   `forest_stand.gd:kind_of()` (a region table and four name words, data/render/forest_density.json); a region's `canopy` makes
   every room a dark wood. The read `trees` row (density none..impenetrable, canopy, age; about 29.7k rooms in
   data/overlays/readings_land.json.gz) has no reader in bake/ or src/. Accents (thicket, thorns) reach the paint and the side
   barriers only. So: 14630 read "thick, closed" stands a handful of trees; 115499 read "scattered ... a few smaller ones still
   living" is a dark wood; 112047 (MOUNTAINS, "Towering trees") can never have a tree; 112121 read "thicket, whole" has it on the
   sides only.
4. **Where a room is solved.** The 124 land rooms of miniatures (found.json `bake.land_rooms`) have no `positions` row, so
   `bake/room_heights.py:room_heights()` (`prior_of(rooms[i]["x"], rooms[i]["y"])`) seeds them at MMapper's cell, not where they
   are drawn; a displaced patch's long ways are cut from the solve, and `bake/miniature_levels.py:level_of()` ("cells") keeps the
   median of its own planes. space:dense-forest (17534-17538) stands at 41.3 in one cell whose neighbours are 26-33: the cone
   hill of MAPEDIT.1152.
5. **The hand's height statements say half of what was asked.** `level` has no anchor (HS.822: the high bank 11923 came DOWN from
   2.25 to 1.05 to meet 11897; `held: true`; the deck 11924 at 2.64 now hangs over both banks). `at` pins a number where the ask
   was "the local top" (HS.756 held, the peak is lower than its neighbour). `above` has no upper bound (HS.771: 3 asked, 25 got).

## Why it was possible

- The readings were built as DATA ("first step: data only") with no rule that a stored field must have a consumer. `trees` is
  validated by tools/land_fields.py check_trees() and scored by tools/lc_score.py, so every gate is green while nothing draws it.
- Rule 1 of the land compiler (2026-11-12) made passability the only source of shape: "height is only a means". Right for closed
  sides; it left names like Hill, Peak, Knoll and forms like hilltop without any height rule. `side_forms()` still labels the room
  `crown`, so the data looks as if the rule ran.
- Two descriptions of one side: the letter (from the words) and the step (from the solve). Nothing ties them; the "Drawn" claim
  read the first.
- Two positions of one room (MMapper's cell, the drawn rect) with no single accessor; route A (2026-11-29) fixed the land
  compiler's reads, not the height solve's prior.
- Planting has two deciders (terrain match, region canopy) written before the readings existed; the readings were added beside
  them (cover paint) instead of replacing them.
- Tests guard that readings parse and that hills with closed sides lift. No test states "what the words ask is met or listed".

## Why it was hard to fix

- For 7 of the 9 broken tickets nothing was tried. MAPEDIT.1155, 1159, 1162 and 1194 say in their records "there is no hand layer
  for trees on a room ... Left open"; 1152 and 1275 have no outcome. The 2026-12-01 sweep staged them as landed. There was no lever,
  so a map-edit worker could not fix them, and the class ticket (the "vegetation track") was never filed.
- FIX.499 was filed as the class on 2026-11-14 with "Commit: none"; the only landing under it (ae3ecfe30) reworded the panel. The
  room itself got a per-room statement (HS.658). The class count never ran.
- The per-room fixes used the hand statements, which cannot carry the ask (Problem 5), and their check (`held`) passed on the
  literal half. HS.822 was written, baked, reported held, and made the bridge worse. HS.756 held while its neighbour passed it.
- Heights need a full bake to see; workers do not bake; the tickets say "unverified until the bake" and nobody returned.

## Solution

One idea: **every land or growth word the reading holds becomes an ASK with one owner, and the bake writes for each ask
"met" or "not met, because ..."**. The count of unmet asks without a reason is the contract, ratcheted to 0.

1. **The ask table** (new, `bake/land_asks.py`, written to data/world/land_asks.json by the bake). One row per room and ask,
   built from room_land.json.gz, readings_land.json.gz, name facts and the hand layers:
   `top` (summit of a hill body: over every non-member room and room-less cell round the body by PROMINENCE[knoll|hill|peak]),
   `face` (side: the high room over the low by FACE_LEAST or the words' size), `flat` (a room whose form is flat/valley_floor inside
   a patch: within a step of its walked neighbours), `trees` (density, canopy), `under` (thicket/brush: none|patches|whole),
   `bare` (name or words: Bald, barren, treeless). Each row: room, kind, value, source (lc-3 | name | hand), quote, and after the
   bake `met`, `got`, `why`.
2. **Heights: tops.** In `bake/landform_field.py:hill_lifts()` add the prominence rule for `top` asks (summits first, flanks by
   the existing smooth-inside rule; walks stay walkable through the existing clamps; FACE_LIFT_MOST stays the cap and what it
   cuts is listed `why: capped`). Remove the "crown with hill_lift 0" state: a crown either stands or is listed.
3. **Heights: faces (FIX.499).** Every room_land `face` edge and every wall-kind `fact_words` side becomes a row of the story's
   solve through the existing `landform_field.face_rows()` shape, hill or not. The side letter is then derived from the solved
   step in ONE place (delete the write of the letter from words in bake/closed_sides.py; `fact_words` stays as the look only).
   "Drawn" = a face in planes_faces.json on that side of at least the ask: one function, used by tools/room_record.py,
   tools/room_notes.py (the panel) and the verifier.
4. **Heights: one position.** One accessor `drawn_cell(room)` (realised rect centre, else positions, else the map cell) used by
   room_heights()'s prior, at_cell and every "who stands beside" read. For a displaced space with land rooms, replace the cut
   long ways by a clamp from each front room to the room it enters (a walked step unless the way's words say up or down).
   Delete the "cells" median branch in miniature_levels.level_of() for spaces that have a front room on the land.
5. **Hand statements carry the intent.** bake/hand_layers.py: `level` requires `anchor` (the room that stays); new kind `top`
   (rooms [X], by_at_least B: X over every room round it), which replaces `at` wherever the reason says peak/top (migrate the 93
   `at` rows by their reason, the rest stay); `above` takes optional `by_at_most`. A bridge deck's ends join the solve: deck end
   floor within STEP_MAX of the room it leads to, one rule in bake/settle.py for every bridge (no per-bridge statements).
   `held` is true only when every part holds; a statement with `request` blocks its ticket's stage until held.
6. **Growth: one record, one reader.** bake/cover_stage.py writes `growth` per room into cover.json (trees density/canopy/age,
   under, bare, basis), filled like the cover (own words, name facts, hand, neighbours, area, terrain default). The terrain
   default table takes over what `match terrain`, forest_density.json's regions and the region canopy decide today, so behaviour
   without words is unchanged. `terrain_dressing.gd:build_details()` takes the growth record and plants from it for EVERY
   terrain (trees on a MOUNTAINS room that reads forest; none on a camp path that reads cut; standing undergrowth on the floor
   for `under: whole`). Delete ForestStand.kind_of()'s region/name logic and the `deep` override as deciders (they become rows
   of the default table). Extend lc-3's name facts (tools/land_fields.py NAME_KEYS) with growth words: Bald, Forested, Thorny,
   Dense, Barren. They rank BELOW the room's words (ADR 0211, the user 2026-12-02 on MAPEDIT.1194: "keep the grass etc"): a
   name fact applies only where the description names no cover or growth of its own.
7. **A hand lever.** data/overlays/growth_hand.json (room -> trees/under/bare, with reason and request), read by step 6 above
   name and words. Map-edit workers get the lever the four tickets said was missing.
8. **Delete** after the steps: the letter-from-words write, the "cells" median for fronted land spaces, kind_of()'s tables as
   code, per-room HS statements that a `top`/`face` ask now makes (list them, drop those the ask reproduces).

Order and size: 4 (S) and 5 (M) first, they fix today's three height tickets; then 2+3 (M, one bake, big diff: expect many rooms
to move, so compare.py before/after and a look at ten of the user's rooms); then 6+7 (L, runtime plus bake, no height change).
Three packages, one ticket. About 3-4 worker days.

## Acceptance

- Meet the land height, cliff, deck and placement requirements in the contract tests below or report the specific unmet request.
- In step 6, explicit tree density in the room description takes precedence over a name or regional default. A scattered stand stays sparse, including inside a dark forest. Tree-free ground stays free of automatic stands.
- A mountain that describes trees keeps its rock dressing and gains trees. Preserve the walking area, paths and hand placements. Rooms without growth evidence retain their default behaviour.
- The remaining growth, undergrowth and hand controls follow steps 6 and 7 above.

## Contract tests

All on rules any map satisfies; each is a count with a ratchet to 0 and a reasoned exceptions list written by the bake.
- `tops`: no hill summit without `met` or a `why` (today 718 of 1490 fail the 0.5 form of it).
- `faces`: no word-cliff side with a room across under FACE_LEAST without a `why` (today 175; 85 under 1.0); no side letter C
  with a step under CLIFF_WORDS_FROM.
- `drawn = drawn`: for a sample world, every side the panel calls drawn has a face in planes_faces.json (unit test on made-up rooms).
- `one position`: every land room's prior is sampled inside its realised rect; every fronted, non-perch space stands within
  STEP_MAX of its front room or has a worded reason.
- `statements`: every `level` has an anchor that did not move; every deck end is within STEP_MAX of its bank.
- `growth`: a room with trees none/scattered stands at most N trees, thick/impenetrable at least M (ForestStand.ASKED/STOOD are
  already kept on the room); `under: whole` stands undergrowth inside the room, not only on its sides.
- Architecture: the dressing takes the growth record; reading `room.terrain` to choose what to plant outside the default table
  fails tests/architecture_smoke.gd.
- No reader, no field: a test lists every field of readings_land.json.gz and its consumer; a field with none fails (this is the
  test that would have caught `trees`).

## Verification on the user's rooms

After each package, off-screen pictures and the ask table's rows (met / got):
- 116754: floor over 116732, 116725, 116753 by the hill's prominence; Fornost seen below to the south.
- 112047: over 112089 (north) and 112090 (west) by a peak's prominence; trees standing on it, closed canopy.
- 3481: face north to 4312, at least 6; the panel's Drawn line and the picture agree. Then 3480, 5557, 117803.
- 17535: the five rooms within a step of 757 (about 31), no cone.
- 11897 / 11924: 11897 at 11923's ORIGINAL 2.25 or the deck's 2.64 less a step; both deck ends land; the room's ground dry.
- 8552: the stream about 3 under the bridge 8537 (by_at_most), or the user's word on how deep.
- 14630: at least the thick count stands; 115499: a few small trees and stumps; 112121: undergrowth across the floor;
  5911: no tree on the top, bare top by the name (with the ADR).

## Covers

| item | room | what | cause |
|---|---|---|---|
| REQ-20 | 22650 | the peak is not part of the terrain any more (outdoor room stacked on storey 1) | added 2026-12-02 |
| REQ-76 | 14631 | the land skin torn round a tree platform (outdoor rooms stacked on storey 1) | added 2026-12-02 |
| MAPEDIT.652 | 3481 | cliff north not drawn, Drawn claimed | faces (3) |
| MAPEDIT.1105 | 11924 | bridge hangs, no landing | statements, deck ends (5) |
| MAPEDIT.1106 | 11897 | lift the room, out of the water | statements (5) |
| REQ-38 | 11897 | 0.5-1 m higher, not under water (height part) | statements (5) |
| MAPEDIT.1152 | 17535 | "why is this a hill?" | one position (4) |
| REQ-56 | 17535 | same room, same picture | one position (4) |
| MAPEDIT.1159 | 112047 | peak not a peak, not forested | tops (2), growth (6) |
| REQ-39 | 116754 | not much of a hill | tops (2) |
| MAPEDIT.1155 | 115499 | trees cut, still a forest | growth (6) |
| MAPEDIT.1162 | 112121 | undergrowth only on the sides | growth (6) |
| MAPEDIT.1194 | 5911 | "bald" with trees and grass | growth (6, name facts) |
| MAPEDIT.1275 | 14630 | forest with 3 trees | growth (6) |
| REQ-36 | 8552 | valley too deep | statements (5, by_at_most) |
| MAPEDIT.1108 | 116754 | "this got to be a HILL" (same room as REQ-39) | tops |
| MAPEDIT.1032 | 9513 | "yeah, it says a hill!" | tops |
| MAPEDIT.661 | 4925 | "where is the HILL the room name literally states?" | tops |
| MAPEDIT.373 | 120978 | "this should be a hill, a proper hill" | tops |
| MAPEDIT.350 | 120256 | room east named in the hill, no hill east | tops |
| MAPEDIT.355 | 120483 | a hill north | tops |
| MAPEDIT.415 | 11781 | "this should be a hill!" | tops |
| MAPEDIT.366 | 120791 | "so many rooms claiming to be hills" | tops |
| MAPEDIT.653 | 3480 | bottom of the scarp to the north | faces |
| MAPEDIT.705 | 5557 | "where is my steep cliff to the west??" | faces |
| MAPEDIT.578 | 13525 | "this is a mountain cliff - where is the cliff?" | faces |
| MAPEDIT.632 | 117145 | "East is a cliff!" (the hut part is not this ticket) | faces |
| MAPEDIT.589, 590 | 120416, 120423 | "this exit east should be more cliffy" | faces |
| MAPEDIT.592, 593, 594 | 120692, 120481, 120472 | east looks walkable, should not be | faces |
| MAPEDIT.559 | 118365 | "densely packed trees. And I see exactly ONE" | growth |
| MAPEDIT.638 | 118119 | dense woods with a few trees | growth |
| MAPEDIT.961 | 6057 | no forest round the cave | growth |
| MAPEDIT.662 | 115023 | "Overgrown! The room is bald" (the trail part is not this ticket) | growth |
| MAPEDIT.1142 | 15279 | raise this room over the southern one | statements (check after 5) |
| FIX.499 | class | named cliff/scarp/hill not drawn | folded in (2, 3) |

Possibly the same kind, to check against the ask table before assigning (heights too big rather than missing): MAPEDIT.1186
(5703 hills twice lower), 955 (120760 quarry too deep), 942 (13812 fissure too deep), 769 (120469 room drops 100 m), 752 and 959
(peaks/spike to remove), 1019 (9606 landmark much higher), 655, 704, 674 (FIX.499's list; not open or not found in my listing).

## Not this class

- REQ-83 (113517 Excavated Tunnel, "cave is still broken here"): an underground cave shell drawn as black sheets; the caves /
  light class, not land words.
- REQ-38, the fence part ("the fence south should cover the WHOLE side"): a side course on a half-cell room; the walls class.
- MAPEDIT.1194, the grass part ("there is grass"): the room's words say "sides clad in grass, moss and young conifers", so the
  cover is right by the words. The user decided 2026-12-02 (ADR 0211): the words outrank the name, keep the grass; the
  ticket is closed with no change.
- REQ-36: partly a plain request (how deep the user wants the stream); step 5 only makes it expressible.
- Process: 7 of the 9 broken tickets were never worked and were staged as landed by the 2026-12-01 sweep; the pipeline analyst's.

## Handoff / resume

2026-12-20, step 6 first part, fix/land-growth-1220. The dry outdoor cover stage records tree density, canopy, age and basis and projects the stand into surface.cover.growth. The 6,796 candidates in the map input scan are before layout and placement exclusions. Check 115499 (scattered field), 112047 (forested mountain) and 14630 (thick forest). Scattered asks for two to four trees where there is room. Check paths at every detail level. The synthetic active area fixture now bakes its edges and ways. Cover tests and 3,266 fixture checks passed. Remaining work includes the undergrowth and hand controls, age-based appearance, full default migration, heights and the deck-end follow-up. No city or instance geometry changed.

Updated: 2026-12-02 (coordinator)
Commit: none (filed from the root-cause run; analyst notes storage/rootcause-2026-12-02/findings/terrain.md)
Implemented: nothing yet; this record is the analyst's ticket as written.
Validation: none yet
Next action: the coordinator assigns a session; the Covers map edits point here.
Blockers / unverified: the analyst marked which backlog additions were found by title only; check them before closing any.

## Requests of 2026-12-01 held here (verbatim; filed 2026-12-02)

The user's own requests from their install, analysed in the root-cause run and taken off the requests Worker once held by this
ticket (the user, 2026-12-02: "If the tickets have either mapedit OR fix ticket filed, then they may be removed"). The picture of
each is kept at <keep>/finds/request-pictures/<request id>.webp.

- REQ-20, request 6199e6cf145b05298ed1c161e60d157b, 2026-12-01 21:07, room On Top of the Huge Rock (22650): "this peak is somehow completelly broken - it is not part of terrain anymore, but it has to be. Also the ledge flickers"; picture <keep>/finds/request-pictures/6199e6cf145b05298ed1c161e60d157b.webp. New to this ticket: the peak is not part of the terrain any more (outdoor room stacked on storey 1).
- REQ-39, request aac7a873d81abe110e87dba18e1dfe9c, 2026-12-01 21:33, room Isolated Rocky Hill (116754): "this room is not much of a hill now, but it should be. It has oversight of fornost to the south ..."; picture <keep>/finds/request-pictures/aac7a873d81abe110e87dba18e1dfe9c.webp.
- REQ-56, request 24b24c2dc5d4089ca4e844d4e175b243, 2026-12-01 21:55, room Dense Forest (17535): "Why, is, this, a hill? Fable list"; picture <keep>/finds/request-pictures/24b24c2dc5d4089ca4e844d4e175b243.webp.
- REQ-76, request 68a8344c9b42df4f53a00b4a401aff9b, 2026-12-01 22:38, room In the Tree (14631): "terrain is broken around this tree platform"; picture <keep>/finds/request-pictures/68a8344c9b42df4f53a00b4a401aff9b.webp. New to this ticket: the land skin torn round a tree platform (outdoor rooms stacked on storey 1).

## Covers (2026-12-02)

Open P1 fixes that are cases of this ticket (each carries `covered_by: "FIX.798"`); its proof checks each one's acceptance:

- FIX.376: Rooms named as hills drawn on flat land (Greenway hills, Small Hill by the Greyflood; MAPEDIT.350, 355, 366, 3
- FIX.499: A cliff, scarp or hill the room's words name is not drawn, while the panel claims it is (Drawn/Missing disagre

### Call C findings (UI Fixes, 2026-12-03)

Fable's call C (`<storage>/fable-1203-night/PLAN.md` "Call C", the side report `<storage>/cities-icons/hand-unfit-17.md`): the land owes every
hand face line of data/overlays/sides_hand.json (kinds that compose to cliff_face, earth_bank or ledge, bake/side_compose.py FACE_KINDS) a
step of BANK_STEP or more across its side. Where the 11 sides of A and B stand:

| Side | Room across | Where the land is made |
|---|---|---|
| 5441 N, 5442 E, 5442 S, 5443 S, 5445 E/N/W (the Stoor gorge) | none | space:a-hollow-ridge (portal, floor by room): bake/frame_land.py |
| 5555 N | 5567 (FIELD, on the land) | the story: 3.31 against 3.99 (the field over the river by 0.7) |
| 1199 N | 1197 (FIELD) | the story: 0.88 against 3.09 (stands; D: the side is a way) |
| 112026 W | 111402 (space:entangled-trees) | the planes stage beside a room whose neighbour is in a space |
| 11781 W | 11262 (WATER, -0.01) | the rooms step 7.4; the land drawn between them is level (B: "not on the final land") |

So three mechanisms, one rule ("a hand face line is a height statement across its side"):
1. A room across on the land: a full story bound, the room over it by BANK_STEP at least, which way the words or the first solve say
   (as FIX.841's drops_across()).
2. Inside a frame (the gorge): frame_land's own floors and faces take the line (a face of at least BANK_STEP, the gorge's "sixty feet").
3. No room across on the world's land, or water across: the land beyond the side let down, as area_solve.drop_land() does for an
   area's drop, for every hand face line.

### Step 4 findings (UI Fixes, 2026-12-03, release run 20261203-055829-release-land)

space:dense-forest (17534-17538, "cells", land rooms, front 757 east) stands 41.31; 757 stands 30.95 in heights.json. In the fine stage's
surface inputs both stood 41.3125: surface_io.land_rooms_of() seated the land rooms by their way in at 757's floor THEN. The planes stage
later moved 757 to 30.95, while miniature_levels.level_of() ("cells" with land rooms: the median of the land rooms' own planes) kept 41.3.
The land rooms are not in room_heights()'s solve (they are a space's rooms: left out), so the prior is not the place. The cause is that the
planes solve has no tie from a front room to the land room it enters.
Fix (the ticket's step 4, narrowed by this): in the planes solve, a clamp from each fronted space's front room to the room its way enters
(a walked step, unless the way's words say up or down), and level_of() takes "room" (the front's final floor) for a space with a front on the
land instead of the "cells" median. drawn_cell() stays for the readers that place a room by its cell.

### Decisions (the coordinator, 2026-12-03)

Call C: the land owes every hand face line its step, frames included. A frame with a hand face line on one of its rooms gets land
(needs_land() learns that reason); past the side the land rises at least by the face (the words' depth where they give one, else
MapElevation.CLIFF 5.0). Mechanisms 1 (room across: a story bound), 3 (land beyond let down) and the frame's in ONE branch, one owner.
Cities' `moved: no step yet` stays the receipt until this bakes. Pictures before staging: the gorge 5441-5445, 5555 N, 11781 W, 112026 W.

Next action (fresh session): step 4 as above, then call C's one rule (bake/frame_land.py needs_land() and the side's rise; the story bound
for a room across; the land beyond let down), then step 5's rest (at -> top by reason, request blocking its stage).
Call C, decided by the coordinator with Cities (2026-12-03): when frame_land gives a frame land for a hand face line, it WRITES the
frame rooms' floors from that land; the side stage's side_compose.drop_across() reads only the rooms' `floor`, so it measures the step
unchanged. The side stage does not read frame_land.

### Step 4 WIP (UI Fixes, 2026-12-03, tools/room_planes.py)

The cause, measured on the release's surface inputs (planes_probe.py in the storage scratch folder `tmp` + `redhorn`, room_planes.solve() with no side facts,
nothing held): 757's east exit enters 17538, but the two share no side in the solve's `pairs` (the miniature's rooms are drawn small off the
front room's edge), so no meet ties them; the land rooms kept their seated floor 41.31 while 757 solved to 30.99.
WIP: a way-in meet (the front room's doorway, its side's middle, to the land room's middle, W_MEET) and the walk cap (WALK_CAP each way,
hard) for every compass way between a room of the world and a land room that share no side. The probe: the land rooms 35.57-35.70, 757
30.98 (within 4.6). Next: the gate's tests, a look at the other way-in groups (rep `way_in_meets`), then call C.

### Step 4 done (UI Fixes, 2026-12-03)

The dense forest hung AT the walk cap (35.6 over 757's 31.0): its seat 41.3 (surface_io.land_rooms_of(), 757's story floor) stayed its
prior while 757 solved 10 lower. 757 is pulled to 31 by the Nan Duin (265: story 35.9, its water held at 26.2), not by the miniature.
Rule: a land room's group that a walked compass way in ties is placed by that way in; its seat is the prior only of a group no walked way
places (an up/down or a climb). A CLIMB way in is met (W_MEET_CLIMB), not capped. miniature_levels.level_of() needs no change: its "cells"
median reads the land rooms' planes, which now follow their front.
Probe (release surface inputs, no side facts): 34 way-ins, the steepest 2.8 (6339 -> 110050); dense forest 31.0 (96 30.35, 757 ~31).
Rule test tests/test_way_in_walk.py (after the bake): every walked way between a world room and a land room steps at most WALK_CAP. On
the shipped bake it is red on exactly the four groups (96/757 -> dense forest 12.6/10.4, 105535-119914 6.2, 6339-110050 5.3): it waits
for the package bake.
Next action: call C (above), then step 5's rest.

### Call C (UI Fixes, 2026-12-03, branch fix/heights-798c off fix/redhorn-steps + fix/heights-798)

One rule: a hand face line (sides_hand.json, a `cliff` line; bake/side_hand.py face_lines(), the one reader) is a height statement across
its side. Each face line now states `way` (up: the land beyond over the room; down: under it) and may state `by_at_least` (else
side_hand.FACE_HEIGHT 6.0, the side facts' hand cliff of no stated height and tools/word_cliffs.py's cut height; the coordinator's 5.0
would leave the face a strip the land smears). Written through tools/side_kinds.py add_line() (--way, --by-at-least; a face line without
its way is refused; drop_sides() keeps them). The 12 lines got their way from their evidence; the Stoor gorge by_at_least 9.2 ("sixty
feet", landform_facts' feet at its 9.2 cap).
1. A room across on the land: side_hand.faces_across() -> the story's full bounds (room_heights' solve `faces_across`, story_enforce);
   its two rooms are a hand statement's (no cap, no reach). A way between the two, one-way too, wins (1197 south into 1199).
3. The land beyond: the face line is a hand cliff side fact (bake/side_facts.py facts_for_map()): the planes' strips and word_cliffs.
Replay of the solve on the release (fix/redhorn-steps as the base): every bound holds (with the story's shifts): 5567 over 5555/5557
6.0/6.6 (were 0.7/1.3), 6601 over 6600 6.0 (3.0), 118729 6.2 (4.4-5.1), the chasm rim 112028 over 112027 6.0 (-6.9: the bottom stood
over its rim). 263 rooms move over 0.05, 55 over 0.5 (the chasm 112026-7 and its way up 111684-7, 5567 and 5549-50). Steps over their
limit 1935 -> 1938.
Rule tests: tests/test_hand_face_lines.py (reader, bound, writer, shipped lines; after the bake every bound stands).
2. Frames: frame_land.needs_land() gives a frame land for a face line on one of its rooms (one frame: space:the-stoor-village, one
   storey, the gorge 5441-5445), and lay_faces() stands the open land past each face line's side the line's height over (under) the room's
   floor, from the natural face line (face_line.toward(), off the cell line) out FACE_HOLD 16 units, then easing back at 0.75 a unit; a
   face runs on past a corner whose other side is a face too (no notch). The gorge: walls 9.2 over the river round 5441-5445.
   The side stage (side_compose.candidates()) lays a face line where no room stands across: the bake makes its step there (the side fact
   on the land, lay_faces() in a frame); before, drop_across() 0 dropped it (the gorge, 107778 W).
Registry: row hand.face_line (owner bake/side_hand.py, drawn_check tests/test_hand_face_lines.py).
Pictures after the bake, before staging: the gorge 5441-5445 (and the Stoor village round it, which now stands on a land of its own),
5555 N, 6600 W, 112026-7, 11781 W, 107778 W.

### Step 5's rest (UI Fixes, 2026-12-03, branch fix/heights-798d on fix/heights-798c)

`at` -> `top` by reason: of the 260 `at` rows, 15 reasons name a peak or a top; 3 ask the local top as a relation and are now kind
`top` (by_at_least: the margin the row's own reason states): HS.20 8260 "must be a peak ... the local top" (3.2), HS.755 111681 "above
all four neighbours" (1.0), HS.756 112047 "the local top over 112044, 112089 and 112090" (1.5; 112090 had passed it at 29.22, the case
this step names). The other 12 stay `at`: a number the user gave (HS.23 "current height is ok", HS.689 "~79"), a horn's seat that
holds the room flat (HS.716), a room lowered on purpose (HS.753, HS.757: a `top` never lowers), HS.153 (chose `at` over `above` by its
reason), and water levels, feet and slopes. The plan's "93" was the count before the hand layer's later rounds; the reasons decide.
heights_hand.json's comment documents kind `top`.
A statement with `request` blocks its ticket's stage until held: tools/land_stages.py move() reads the landing's
data/world/heights.json (`statements`, `hand_floors`); a landed ticket one of whose statements the bake did not hold goes to `fixing`
with "HS.n: why" instead of `shots` (unheld_asks()). tests/test_fixes_trailer.py holds it.
Next action: step 6 (growth: one record, one reader) or what the coordinator gives next.

### Fable's review of 2026-12-03, done on fix/floor-guarantees (UI Fixes)

Row `room.floor` (owner bake/story.py; the later writers listed; state open, under FIX.365 now P0) and one read-back: bake/story.py
story_enforce() records every bound it gives by kind (fall, hill_face, canyon_wall, sea_cliff, hand_drop, hand_face_line, kept_step) in
heights.json story.guarantees; bake/verify.py guarantee_faults() reads each back from the final floors and lists the broken ones by kind
(notes, the hand's statements stay the red). tests/test_floor_guarantees.py. hand.face_line's row: owner face_lines(), its record and the
verify guard. Evidence of who chose: the 6 `level` anchors and the 12 face lines' way say in their reason/evidence that UI Fixes chose
them (FIX.798, 2026-12-03), not the user. Left: the face lines' receipts through bake/hand_receipts.py note() once FIX.832 slice a
(fix/hand-receipts) is on this chain; until then the read-back's hand_face_line kind answers them.

### The floors' read-back after bake1204 (UI Fixes, 2026-12-04)

bake/verify.py guarantee_faults() on main 570a0b780: hand_face_line 16 held, 0 broken; hand_drop 4/0; fall 7/0 (the planes stage holds the
hand's bounds' rooms since bake1204). Still broken by a later pass: hill_face 43 (of 977), canyon_wall 14 (of 289), sea_cliff 4 (of 7),
kept_step 1781 (of 30330). Not the planes stage this time: replayed on the release's snapshot (tile 379..413 x -83..-49), 101155 over 7495
stands 1.59 apart already at the write stage (the story asked 4.6) and the planes keep it. So the face kinds break between the story's
solve and the write (the exact pass, the fine stage's keep and water levels, the miniature seats): the next step is a solve-to-write replay of
one such pair to name the pass, then the same rule as the hand's bounds (hold, or a row) in that pass.

### Step 4: one position (UI Fixes, 2026-12-04, wide5/ui-fixes)

`drawn_cell(room)` and `rect_of(room)` in bake/rect_points.py (the one rectangle accessor, FIX.800 step 8): a room's rect
(spaces.apply_rects()) else its cell (x, y: spaces.apply_positions() already writes the hand's position there, MMapper's kept as
`mmapper`). Readers: room_heights()'s prior and both cell indexes and its "who stands beside" reads (drawn_at(): the middle rounded half
up), water_rules.water_banks() (the same index), crest_planes (ctx_rect()). tests/test_drawn_cell.py.
Not done, on purpose: the "cells" median in miniature_levels.level_of() stays. With the way-in clamp (the first half of step 4, landed)
the land rooms of a space follow its front room, so the median of their planes already sits at the front's floor within a walk step;
replacing it by the front's floor would lay the built rooms of a square (Hobbiton Square) off their land rooms by up to WALK_CAP. The step's
aim (no space's level from a stale median) is met by the clamp.

### Step 5 rest (worker, 2026-12-04)

Already on the branch before this round (19a262e75, eff893e1e, 04b94a35d, 15a0e8012): `level` names its `anchor` (story.story_hand() lists a
level without one "no anchor"; the solve and keep_statements() hold the anchor, the others meet it), `above` takes `by_at_most` (validated:
a number not under by_at_least; applied by keep_statements()' caps), kind `top`, the `at` -> `top` migration, and `request` blocking the stage.
The 6 `level` rows carry their anchor and say in their reason it was chosen by UI Fixes from that reason: HS.649 3488, HS.650 3487, HS.657
3482, HS.696 5549 (the deck end), HS.811 5875, HS.822 11923 (the high bank stays). Nothing redone here. The refusal stays in story_hand() (a
listed row, held false), not a stop in hand_layers.py: hand_layers checks a statement's kind only, and a stop there would end the bake on one
row the story already lists.
This round:
- A deck's ends: bake/settle.py deck_ends(), one rule for every bridge and deck (settle_surface() runs it after the decks and
  settle_bridges()): each bank of open land a deck leads to stands within STEP_MAX (bake/grid.py STEP_MAX = data/world/bake.json
  heights.step_max, 2.4) of the deck's floor; the deck keeps its floor (banks, clearance, a held bank) and the bank comes to the step. A
  built bank (its group stands flat), a deathtrap, or a bank two decks ask of too far apart is listed (`deck_ends_unmet`), not moved.
  Registry row bridge.deck_end (owner settle.py:deck_ends; drawn_check names the rule test, a baked read-back is still to write: the
  unchecked ceiling is at 28). tests/test_bake_rules.py's "low banks" check now expects the low bank risen to the step.
- `held` is every part: bake/story.py statement_held() (story_finish()): an `above` holds only within by_at_least AND by_at_most; a `level`
  only with every room within the tolerance and its anchor among its rooms; a failing row names its `parts`.
Tests: tests/test_statement_intent.py (deck ends on made-up rooms; held per part).
Not done: fine_stage's later passes (keep_statements, water floors, rim_decks raising a deck to its rims) may move a bank or deck after
deck_ends(); a read-back of every deck end against its bank in bake/verify.py is the next guard (the contract `statements` names it).

### Step 5: the deck ends read back (2026-12-16, fix/stab-798-800-1216)

The rule and the record share one pair list: bake/land/settle.py deck_banks() yields the (deck, bank) pairs deck_ends() holds, and
settle_surface() returns them as `deck_end_pairs`. fine_stage.py hands them on with deck_ends()' `unmet`, and the world bake writes both
as heights.json `deck_ends` {pairs, unmet}. bake/verification/checks.py deck_end_faults() reads every pair not listed as unmet against
the floors the bake wrote last (`fixed` for the deck, `rooms` for the bank). The release verify counts the pairs off by more than
STEP_MAX as `deck_ends` (data/count_bands.json, base 9, fail on any above). Registry row bridge.deck_end names the guard.

Measured on the 12-16 world (the landing store's settle input, today's heights.json): 125 pairs, 4 listed (built or deathtrap), 112
held, 9 off. Each of the 9 is an open bank that a pass after the settle moved again:
7176-7177 Old Trail -6.16, 12833-12834 East of a Small Bridge -4.60, 21924-21923 On a Flet +4.16, 118738-118739 Mountain Slope -3.97,
14893-14894 Hollin Road -3.92, 12833-12832 West of the Small Bridge -3.38, 13669-13668 Mountain Plateau +2.95, 119246-119247 Mountain
Slope -2.80, 7014-6986 Bruinen River Bluff -2.51 (bank minus deck).

Next: find the pass that moves each bank back (keep_statements, water_floors, flows_let_down, rim_decks or the planes stage's bridge
floors) and make it keep the deck end. Then lower the band to 0 and make `deck_ends` a rule check.
Review (fresh agent, 2026-12-16, VERDICT LAND; <storage>/branch-review-1216/stab-798-800.md): a heights.json without the record now
fails (`deck_ends_record`, a rule check) and a pair whose floors the bake no longer writes counts with the ones off the step, so the
read-back cannot pass without reading. Left for the next step: the band counts, not names, the 9 pairs; the bank is read at `floor`
as statement_faults() and guarantee_faults() read it.

### Slice: the read-back measures with the rule (2026-12-16, fix/798-deck-readback-1216)

The Codex worker's rescued branch (worker/632f80481b21: settle.deck_end_gaps() over level exits, a logged listing in bake/tools/verify.py)
is superseded by the read-back above and not taken over: it derived the pairs a second way and only logged. What was still copied: the
read-back compared the gap with the step itself. bake/land/settle.py deck_end_gap() is now bridge.deck_end's one measure; deck_ends() (the
listed built, deathtrap and decks-apart banks) and checks.deck_end_faults() (with the record's rounding slack) both call it. No change in
what the bake writes. Still open: the 9 banks a later pass moves (Next above), then the band to 0.

## Validation

Named checks: a new test: test_land_words_met.py (to be written by the fix: a summit stands over every room round its hill, and every read land word is met by the bake or listed).

## Capture

Capture rooms: 116754, 112047, 14630, 115499
Look from the south at the summit and its neighbours.

## 2026-12-20 Standing growth and summit solve

fix/land-under-1220 46b83fc783 includes caa516ae6f. Pushed, coordinator 723db8ca5f7f. 3271 active-area checks, gate 5 Godot and 33 Python modules. 9811 source profiles including 392 absent from heights. Check 112121 whole thicket and 115499 local camp scattered trees. Independent fix/land-tops-1220 c8961bc759 sent 4bfe8b905fac, 27 focused checks and 30 gate modules. Trial against old floors before clamps met 1434 of 1480, 43 capped and 3 without surrounding rooms. summit_solve measures room solve only. 116754 reached 13.3154 vs 116732 at 12.8154. 116725 at 13.5 is a diagonal separate hilltop, outside this rule and still unmet. Need final floors, roomless cells, broader terrain work, ADR 0212 land.growth and land.summit review, bake and visual checks.

## 2026-12-20 Summit follow-up

fix/land-summit-audit-1220 543885b76a includes c8961bc759, pushed, landing request af96596bafd9. Study docs/architecture/summit-lifts/README.md lists all 46. Restoring vertical exit and canyon holds in the isolated trial leaves 31 capped, 12 held and three with only down exits in that set, with 81 more unmet outside it. The nearby-only alternative loses 87 previous passes, so the existing rule remains. Step 10 summit_floors measures the actual bake with reasons. Check that report before deciding terrain changes. 43 focused checks and 30 landing modules passed.

## 2026-12-20 Local summit classification

ADR 0443 implemented at 18b16b4c2e including 543885b76a and c8961bc759. Independent ADR 0212 reviewer LAND after the one-way walk correction. Landing gate passed 32 modules and the targeted run passed 88 tests. Reading the original 46 retains 26 including the frozen summit basin 118735 and the higher peak 118734 east of it. See docs/architecture/summit-lifts/README.md. Recheck step 10 final floors and pictures after package bake.

## 2026-12-20 Local trial

Local comparison rerun with the drawn layout and one isolated hill_lifts call on existing core floors at 18b16b4c2e. 649 of 668 met, 16 lacking a lower comparison, 3 capped. Of the original 46, 20 excluded, 23 met, 9606 and 119097 lacked a lower contact and 16327 hit the cap. The frozen lake 118735 stood at 83.11 m, Howling Mountain 118734 at 86.36 m. These are trial heights pending the package solve.

## 2026-12-20 Growth review

Growth follow-up 07e71ccf43 contains 46b83fc783 and caa516ae6f. Independent ADR 0212 reviewer LAND. Active area smoke 3273 checks, landing gate 5 Godot tests and 33 Python modules passed. Coordinator request 8855fe3b0874 for separate bake. Summit tip 18b16b4c2e confirmed in win1300-1220.

## 2026-12-20 Three remaining local comparisons

Checked the remaining three of the original 46 against descriptions, drawn contacts, and existing core floors. 9606 Atop the Carrock is a stone top, down only to 9601 with matching carved steps. No horizontal contacts. Ground delta +1.25 m, deck reading gap 4.6 m. Verify visible elevation independently. 119097 shares the hilltop west with 119096, level at 88.3164 m in trial. Only other contact 15176 rises south to 91.4951 m. No lower side of its own. Check level relation and uphill direction, never chase the ridge. 16327 Lofty Zenith is an explicit apex. North 16326 Verdant Mesa is a closed smooth contact with a climb west to another summit 16333, no descent from Zenith stated. Existing 44.5566 m to 59.4658 m target leaves 5.7092 m after cap. Even excluding the mesa, east basin 16392 requires at least 49.8594 m while south basin 16328 limits the summit to 47.6441 m at the 6.9 m climb limit with unchanged neighbours. Recheck these floors jointly after bake. No cap or classification changes. Separate all-map capped set includes 118541 and 111890 outside the original 46.

## 2026-12-20 Lofty Zenith follow-up

User 2026-12-20 “Go on, fix Lofty Zenith and its surrounding terrain while we wait for the bake. Use the room descriptions.” Follow-up fix/land-zenith-1220. DeepSeek read the local descriptions. The upper room is an apex and both lower rooms belong to Sheltered Basin. The mesa is a plateau on the way down from a different summit. Use relative statements in the shared solve with the existing climb limits. No absolute heights or map moves.

## 2026-12-20 Local terrain replay

cf9335a986 atop the summit package. HS.993 through HS.1001 relative only. Requested 1 m over the immediate mesa (0.5 m gave 0.497 in a first replay), 3.5 m over the two climbing basin approaches, Cloudcapt above the basin and Regal Cliffs, and the walk from Highland Dale down through Angular Canyon into Hidden Hollow. The first changes alone steepened the reversed canyon walk. Replayed story_begin and story_enforce in a 373-room neighbourhood of each real solve window (2,-2 and 3,-2) using stored stage 5 rh_height, neighbours, limits and trial shifts from win1300-1220. Hand rows held 9/9 at float16 on both. Zenith 54.885 m, mesa 53.609, south basin 48.131, east 48.238 before rounding. Climbs under 6.9 m. No newly over-limit steps or newly lost local summit comparisons. Over-limit pairs in this partial replay 60 to 55, unrelated existing unmet bounds remain. Check all nine receipts, mesa over Ashen Vale, Mountain Summit west, the Cloudcapt range and the canyon walk on the next bake. Current win1300-1220 predates these rows.

## 2026-12-20 Craggy Summit and Thorny Bluff

The other two capped tops in the isolated lift trial were Craggy Summit 118541 and Thorny Bluff 111890. Two DeepSeek readings plus adjoining descriptions support a lower snowy summit over Steep Slope, Snow-covered Slope and Narrow Pass, and a wooded knoll over Dusky Copse and Bent Woods below Twisted Ridgeline. Inferences include the eastern ridge above the bluff, the sheltered approach below the snowy slope and a climb east along the rugged pass. HS.1002–1015 give relative grades. Positive higher contacts leave the summit rim but retain their own grade checks. Replaying three regional solves against a control without these rows held all fourteen after float16 rounding, including all nine Craggy bounds in both windows. Closest lower contacts after story were 2.025 m and 1.550 m. No new over-limit steps or lost lower contacts in that comparison. The first ten rows alone made two existing over-limit paths worse. Four bounded approaches and applying maximums before the fine keeper corrected those. c450dbf57a shares those bounds with silent rooms. Verify final receipts, walks and pictures in the next bake. These trial counts are distinct from the full bake audit.

## 2026-12-20 Craggy Summit and Thorny Bluff

Wider check of c450dbf57a against a paired regional control. All 18 direct Craggy and 11 direct Thorny walk limits pass. Farther west, existing excess on 7777–7778 grew from 5.21 to 10.34 m and 7776–7777 from 4.88 to 7.12 m before fine placement. Check these on the actual baked floors before landing. DeepSeek compared twelve trial combinations. Extending bounds through the western high pass into Rising Hills transferred excess, broke receipts or created new violations. Removing HS.1006 put the snowy slope below the pass and missed other grades. Kept the fourteen, no trial variants. Treat persistent western excess as open terrain work. ADR 0212 LAND c450dbf57a after sharing the accepted maximums with silent rooms. Landing gate passed two Godot tests and 34 Python modules. 51 focused tests passed.

## 2026-12-20 Engine preservation of terrain relief

User direction 2026-12-20 “We need to solve the root cause - issue in the engine itself.” and “Land your work and continue with something that makes more sense”. Keep c450dbf57a queued. Address classes of failures in the engine, no more individual grade edits. Of 668 measured tops the prior bake reported 159 short after solve and 18 capped. The story pass retained hill faces but discarded established summit rims. A trial adding weighted inequalities recovered 41, 24 and 47 in three overlapping regional replays but introduced 6, 4 and 3 over-limit steps. Rejected. Branch fix/terrain-keep-relief-1220 8cf0431125 instead keeps independent standing tops within their original cap and one correction of the base. Excludes both sides of level walks including one-way links. Honors shifts, fixed rooms, ordered bounds and walk limits. Replays compared with c450dbf57a recovered 15, 10 and 23 in 3,-1 4,-1 2,-1 respectively with zero lost tops, zero new or worsened over-limit walks and unchanged short counts. Windows overlap, do not add them. 54 focused tests passed. Verify the step 10 final-floor census and paths in the package. Changes no hand data.

## Landed general summit rules

Summit rules through 18b16b4c2e landed in f2aef37242. Later relief and growth changes are separate.

## 2026-12-21 Walk gradients after relief

Grass footing bdbdddf3456a reported win2200 stage 5 ground floors 7776–7778 at 82.9854, 90.0820, 100.4316 m. Walk deltas increased from 4.92/5.17 to 7.10/10.35 m. Retain for engine relief follow-up after step 10. No local room edits.

## Terrain and growth landed

3695962465 includes 8cf0431125 and 07e71ccf43. Step 10 reported 403 of 668 summit floors met. Short after solve improved from 159 to 146, capped from 18 to 15. Western approaches 7776–7778 remain a follow-up. Package verification passed.

## 2026-12-21 win2200 follow-up

Relief and growth landed with win2200 on main 3695962465. The coordinator reported 403 of 668 summit floors met, short after solve down from 159 to 146, capped down from 18 to 15 and 27 outside ground. Acceptance still requires the visual and walk checks. No room-by-room adjustment.

## Map-edit package 2026-12-21

For the verifier of this ticket, two more things to look at:
- MAPEDIT.959, 111644 north: a rock peak of 14.8 to 15.4 still stands in the data at (581,-75.75), before the north exit. This is fault (c) of FIX.618, which was moved here. The user, 2026-11-17: "this room has mountain spike to the north. remove it. it even covers the exit n". Do not close without it.
- MAPEDIT.961, 6057: the cells 1n and 1n1e hold no room, so no hand row can plant them. The forest must come from this ticket's growth on land with no room. The user, 2026-11-17: "why is there no forest around the cave? like 1n, 1n e and a efew rooms further".
Two parts have tickets of their own: 11897 as dry land (FIX.1347), and a name that only mentions a hill (FIX.1385). If 11897 fails its picture here, join FIX.1347 to this ticket.

Capture lines: `m959:111644:side:north`, `rim:6057:orbit:0:0.7:60`

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NOT-FIXED fix: partial (f2aef37242, 3695962465); check: test_landform_field etc (not read) why: record: 403 of 668 summit floors met, 7776-7778 walk gradients follow-up, MAPEDIT.959 rock peak before 111644's north exit still in the data ("Do not close without it"). No `landed:`; request links unclear. not checked: growth half.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
