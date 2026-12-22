---
id: "FIX.537"
kind: "fix"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.537 — One wall dressing per complex (Blue Mountains)
## Goal and scope

The user, 2026-11-15: "Why is like half of blue mountains carved in dwarven style and half in new rough stone? ... Blue mountains
is one complex, more or less. It shouldn't change dressing that easily. Only if the room descriptions, room type (cave, crevice
maybe) strongly suggest that the change is needed." And of 66 Zaram Durinul (MAPEDIT.800, after FIX.530 took the loose archway
away): "now the archway is gone, the wall is this crappy unknown style wall to the west. This room's only ground is some grey
shit ... This wall is the only wall in this room, to the west. I don't get it."

A general rule, not a Blue Mountains case: an area the overlay calls a complex (`data/overlays/regions.json` `areas`: `complex: true`
beside its `culture`) dresses every walled room in ONE of two looks, its people's wall kit or the mountain's natural rock, and a
room is natural only on strong evidence in its own words or its type. Owned paths: `tools/found_gd/rooms/complex_rule.gd` (the rule),
`MapOverlay._resolve_body()` (where it is laid), `data/vocab/room_words.json` (`complex_rule.*`), `tools/dressing_census.gd`,
`tests/complex_rule_smoke.gd`, `tests/dressing_ratchet_smoke.gd` + `tests/dressing_ratchet.json`.

## Acceptance

- Every walled room of the Blue Mountains (INDOORS, TUNNEL, CAVERN, CITY) wears the dwarven kit (whole, or ruined where its own
  words say abandoned, ruined or neglected) or the natural cave rock: no rough-stone look, no plain dungeon kit, no cut-rock kit.
- "Rough" walls, a neighbour's wall look taken over by the readings (`how.walls: building`) and rock underfoot never switch a room.
- A room is natural only where its words say nothing of work and: its own words state rock walls, or call the place natural / say
  nobody worked there, or nobody is read as its builder (a cave by name or terrain, or a plain rock passage).
- 66 Zaram Durinul reads as a dwarven hall: the west wall and its archway are the dwarven kit's, the floor is the hall's paving.
- `tools/dressing_census.gd` lists, per complex, every room that is not in the complex's dressing and why; `mixed` (a third
  dressing) is empty; the share per complex is held by `tests/dressing_ratchet.json` and only falls.

## Validation

`tests/complex_rule_smoke.gd` (fast, made-up rooms), `tests/dressing_ratchet_smoke.gd` (map tier), plain `tools/quick_gate.sh`,
`tools/handover_check.sh`; one preview (sides) with off-screen captures of 66, 64, 119447, 120084, 120054 and a room of another
complex-like place, each looked at against the user's words.

## Decisions and evidence

Decided by Fable, 2026-11-15 (the user may overturn):

- **Two dressings, not one.** The Blue Mountains hold a natural cave system under the mines (120037, 120052-120057, 120087-120099,
  120132-120148: "The tunnels here are natural", "This fissure is natural and there are no signs that dwarves were ever active",
  "no signs of any Dwarven activity", the spiders' lair). Its 32 rooms are exactly the rooms nobody is read to have built, and
  they stay the cave kit as ONE block; plus 35 In a Mine Shaft ("ladders ... fastened into the rocky walls"). 33 of 225 walled
  rooms natural, 192 dwarven (the brief expected about 17: the reading of the rooms' words gave the whole cave system).
- **What switched rooms before** (the patchwork): 19 rooms in the rough-stone look (12 of them only because a neighbour's "walls are
  rough" was spread over its building, 66 among them); rooms with stated rock walls dropping the kit although their words say
  "excavated with utmost skill" (17648 Theddin's Smithy) or "carved with the utmost precision" (120082); "stone walls" of natural
  passages read as hewn rock and drawn in the plain dungeon kit between cave rooms (120055, 120091, 120134, 120139, 120140,
  120144, 120148).
- **Words of work win** (`complex_rule.WORKED_WORDS`: hewn, cut, carved, chiselled, worked, smooth, dressed, excavated, delved,
  dug, masonry, paved, workmanship, dwarven make): such a room is the complex's whatever else it says.
- **State stays the room's**: an abandoned mine is the dwarven kit broken (`dwarven_ruined`), still the complex's dressing.
- **Floor**: a complex room's floor of "rock" becomes the paving every dwarven hall has (there is no dwarven floor model; the
  flags are the kit's floor). Floors its words name as built (marble, tiles, flagstones, rushes, carpet, sand of a park) stay.
- **66's one wall**: 66 has an exit on all four sides. North, east and south are open ways across the great cavern (Gabil Felak:
  "an enormous cavern which extends beyond your vision"), so no wall belongs there; west is the way into Zirakzigil, one of the
  towers that stand in the cavern, and that wall is the tower's. It was drawn in the rough look because 66 and 119449 both took
  "rough walls" from a neighbour; now both are the complex's, so the wall and its archway are the dwarven kit's. No class of
  "closed sides left without walls" was found: nothing to fix there.
- A complex is flagged by hand per area; only the Blue Mountains is flagged now. Moria (a region with `culture`, many areas'
  worth of rooms and the orcs' own parts) is not: flagging it is a design call for its own ticket.

## The user's choice and the rule as rebuilt (2026-11-29, fix/one-dressing-complex from main)

- The user chose, of the great cavern Gabil Felak ("Though the floor is perfectly smooth, the walls are rough, filled with small
  niches and rocky knobs"): **"Rough natural rock"**: its eight rooms (60-64, 67, 68, 73) and the pool 66 Zaram Durinul between the
  mountains share one natural rock; everything else in the halls, the mountains' guild rooms, the spiral and the passages included,
  is dressed dwarven. Two looks, each a whole area. Stated by hand as `masonry: natural` in `data/overlays/readings.json` (nine
  entries quoting the choice), because only some of the cavern's rooms grade their own walls rough: by words alone the cavern
  would split again.
- `ComplexRule.verdict()`: a hand's masonry stated natural is NATURAL (the rock as one block), no longer OWN; words of unfinished work
  (`complex_rule.UNFINISHED_WORDS`: "unfinished", walls scarred by the picks, pick marks) make a room the complex's cut rock (`cut`:
  `masonry: hewn`, the dwarven cut kit). Vig's Shop 0: "This dim tunnel is unfinished and unadorned, the walls still scarred by the
  picks of Dwarven miners".
- "Rough" walls copied from a neighbour (`how.walls: building`) never switch a room: the ten rooms that took the cavern's rough look
  that way (the mountains' guild rooms and their upper floors, the spiral's top and base, the passage 97368, two cavern rooms) are
  the complex's.
- Membership stays the area's `complex` flag: on the 2026-11-25 map 97 of the halls' rooms carry MMapper's area "the Blue Mountains"
  (18 on the old map), one (34 Khazad Kheled-Baruk) none; the census lists what it leaves out.
- Before census (main 87ffdbec9, `tools/dressing_census.gd --space=space:the-dwarven-halls-of-the-blue-mountains`): 93 of 110 rooms
  dwarven (3 ruined), 15 rough stone, 1 natural (35 In a Mine Shaft, rock walls in its own words), 1 no walls (84 A Big Pond).

## Fault after landing (s1129a, f15700394, judged 2026-11-29)

Pictures: the package's shots of 61, 62, 66, 68, 97327, 5, 22 (play, eyes 0 and 180; the Coordinator's s1129a shots).
- Right: the rest of the halls are one dwarven dressing (5, 22, 97327: dwarven walls and paving, no rubble patches).
- Wrong: Gabil Felak is not rough natural rock as ADR 0166 says. 61, 62 and 68 are paved in the regular square dwarven slabs from
  wall to wall, and the cavern's far sides stand as dwarven ashlar walls with pilasters. Only the pool 66 has a rough floor.
- The rule itself gives the right answer: `tools/dressing_census.gd` resolves the eight cavern rooms and 66 to `natural`, no kit,
  masonry natural. So the hand statement does not reach what the bake draws: a mechanism fault (AGENTS.md lessons: find the
  stage that reads it), not a reason for another statement.
- Where to look first: the CITY terrain's street floor (`MaterialRule.street_floor()`, the area's `streets`), which paves a CITY room
  whatever its masonry; and the bake's side kit for a room with no kit (does it fall back to the area's or region's culture kit?).
  Check by the census which other complex rooms stated natural are drawn worked.
- No code tonight (the Coordinator, 2026-11-29: the user decides; the Blue Mountains study is paused).

## The fault found and fixed (2026-11-29, fix/natural-floor-537)

Measured on s1129h's `data/world/edges.json.gz`: the cavern's WALLS are right. Every closed side of 60-64, 67, 68, 73 and 66 has kit
facts cause cave, family natural, kit "". The ashlar seen in the shots is the neighbours' walls through open sides: 119449, 71 and
72 (the guild mountains, still unbuilt, FEAT.285), 18059 (spiral base), 70 (the locksmith) and 69 (Kizdin Crafts). 18059 and 69 stay
dwarven: their words name worked stone (the user, 2026-11-29: "Do as neighbour rooms then"; 18059 "carved in the native stone ...
paved with marble, black onyx sconces", 69 "a majestic entranceway ... constant width and height ... a massive statue").

The FLOOR was the fault: a CITY room's floor is the street's whatever its masonry (the ground shader's CITY type, then
`RoomMaterials.dress_culture_floor()` lays the dwarves' tiles on it, and `resolve()`'s street floor). The rule at the source: a room
whose own entry states its walls natural rock (`masonry` "natural", `MapOverlay.rock_floors()`, set on `MapCatalogue.rock_floors` by
`LayoutPipeline` with the open skies) has a cavern's floor: `PlaceFloor.terrain_of()` gives `PlaceFloor.ROCK_FLOOR` (CAVERN). A look
only: not a natural place (`natural_terrain()` unchanged), so the room keeps its storey and is not laid on the land. Map-wide census
first: the only CITY or INDOORS rooms in natural rock are the nine of the cavern. `tools/dressing_census.gd` now counts a natural room
on a built floor (CITY, INDOORS) as mixed, which `tests/dressing_ratchet_smoke.gd` holds at 0. Test: `tests/place_floor_smoke.gd`.

## Handoff / resume

Updated: 2026-11-29 (Europe)
Branch: fix/one-dressing-complex
Implemented: ComplexRule + resolve(), the Blue Mountains flagged complex, the cavern and its pool stated natural by hand (ADR 0166),
  unfinished pick-scarred rooms in the kit's cut stone, census (with `--space`), ratchet at the measured share, tests.
Validation: complex_rule_smoke 59 checks ok; dressing_ratchet_smoke ok (the Blue Mountains: 115 walled rooms, 103 dwarven, 12
  natural, 0 mixed, share 0.104 under 0.105); quick_gate before hand-over.
Trial trial-bm-537 (laptop, 2026-11-29, storage/tmp/shots-bm-537): the cavern on natural rock, the halls keep their paving. It
  showed small stalagmites on the floor, though the cavern's words say "the floor is perfectly smooth": the cave dressing scatters
  them in every natural room no colonnade fills. Rule added: a room whose words call its floor smooth, polished or level
  (room_words.json "terrain_dressing.SMOOTH_FLOOR", `TerrainDressing.smooth_floor()`) stands bare; about 125 rooms map-wide say so.
  The rock reads a little cold beside the brown paving (the CAVERN ground colour): left for the user's look.
Branch: fix/natural-floor-537 (the floor rule, section above).
Next action: a trial bake with pictures of 61, 62, 66, 68 (the Coordinator), the user's look, then landing.
Blockers / unverified: the pictures.

## Verification 2026-11-30: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The five cavern floors (15297, 37214, 37221, 115405, 118889) look nearly the same before and after; the jagged comb-like steps at the floor edges in 37214 and 115405 are still there. In 118889 the side passage is now behind a rock overhang.

Look at: Eyes views of 37214 and 115405, bottom left: the stepped edge.

Pictures:
- <storage>/tmp/shots-s1129q/cmp/fix537-15297-eyes.png
- <storage>/tmp/shots-s1129q/cmp/fix537-37214-eyes.png
- <storage>/tmp/shots-s1129q/cmp/fix537-37221-eyes.png
- <storage>/tmp/shots-s1129q/cmp/fix537-115405-eyes.png
- <storage>/tmp/shots-s1129q/cmp/fix537-118889-eyes.png
- <storage>/tmp/shots-s1129q/cmp/fix537-37214-orbit.png
- <storage>/tmp/shots-s1129q/cmp/fix537-118889-orbit.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Landed a7fda90ba/a23315931 (natural floor, smooth floors bare); verification 2026-11-30 (b813bebc9) failed: the five cavern floors look nearly the same before and after, comb-like steps at floor edges remain in 37214 and 115405. Owner: BM and cave floors. Table: docs/tasks/triage-stale-1130.md.

## Closed (2026-12-17)

Old-bugs batch 8. Verdict: solved, in the form the later decisions give it.

- The rule is on main, held by a rule test with one owner. ComplexRule.verdict() and MasonryRule.of() own the room's masonry
  (registry row `room.masonry`, FIX.803). tests/dressing_rule_smoke.gd (map tier) holds every walled room of every complex to
  its verdict: the people's kit (whole, ruined or cut), or the cave, and no natural room on a built floor. Run on main today
  (`./run.sh --headless --script tests/dressing_rule_smoke.gd -- --map=...`, exit 0, "2 checks ran"): the Blue Mountains
  have 116 walled rooms; 102 are the complex's (dwarven 91, dwarven_cut 9, dwarven_ruined 2), 14 natural and 0 own. No
  rough-stone look and no third dressing remain.
- The user's later decisions replace two of the acceptance lines. ADR 0166 (the user, 2026-11-29: "Rough natural rock")
  puts Gabil Felak's eight rooms and 66 Zaram Durinul in natural rock, so "66 reads as a dwarven hall" no longer holds. ADR 0218
  (the user, 2026-12-02: "There should be no such strange limits") removes the share ratchet (tests/dressing_ratchet.json)
  in favour of the rule test above.
- The failed verification of 2026-11-30 judged five caverns of other areas: 15297 (the Redhorn Pass), 37214 and 37221
  (Moria), 115405 (Southern Mirkwood) and 118889 (the Ancient Broken Road). None of them is a room of this ticket. Their
  stepped floor edges are not this rule's subject.
