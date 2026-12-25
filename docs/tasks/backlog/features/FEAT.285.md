---
id: "FEAT.285"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted caves list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.285 — Blue Mountains halls as one place: levels, sculpted mountains, mines under the city, one dressing
## Goal and scope

The Dwarven Halls of the Blue Mountains (Thorin's halls in Ered Luin) built as the place their room texts describe. That means one
complex with four levels stacked in the stated order, a great cavern holding three sculpted mountains and a pool, a painted-sky avenue,
a real outdoor park on a promontory, and the mines directly under the homes. It also means one wall dressing across all of it.
Legendhomes are out of scope; they are their own spaces already.

**Parked by the user, 2026-11-15:** "We will return to it later, when all the instruments and fixes to them are done." The
instruments are the topics given to the "Special objects" session (models, miniatures and special objects: seats, embedding, a
special room owning its own sides) and to the "Land and skins" session (land shape and props on the land). The work stays with
the desktop coordinator, New Coordinator. It is not handed to the ThinkPad.

The user's words that started it (2026-11-15):
- "started reading the blue mountains city room descriptions and realized, that they read very differently from what we see. They
  mention buildings to the sides, huge mountains seen from the openings in the mountains (??). At the same time the rooms state they
  are indoors. There are some slopes, mountain paths, caverns mentioned etc."
- On the stopped dressing work (FIX.537): "Why is like half of blue mountains carved in dwarven style and half in new rough stone?
  ... Blue mountains is one complex, more or less. It shouldn't change dressing that easily. Only if the room descriptions, room type
  (cave, crevice maybe) strongly suggest that the change is needed."

## Materials

- The survey page, with a cross-section, plans per level, the mines plan and text against game:
  https://claude.ai/artifact/5FBJ8dauaoGKFic6JqQpvY (private; its source is in the knowledge folder below).
- The knowledge folder, `indemma-knowledge` branch `reading/blue-mountains-halls-1115`, folder
  `readings/blue-mountains-halls-2026-11-15/`:
  - `room-texts.txt`: all 279 rooms in walking order from the gate, with exits, flags and contents.
  - `survey.html`: the page above.
  - `game-layout-2026-11-15.json`: today's game space, storey and position of every room, from `tools/space_dump.gd --all`.
  - `legendhome-rooms.json`: the 43 legendhome rooms left out.
  - `rooms-all.json` and `room-keys.json`: the 279 room ids and their overlay keys.
  - `plans.py` and `page.tpl.html`: the level sets and room categories, and the drawing.
- The stopped dressing work: Indemma branch `fix/one-dressing` at f23c1ff21, a WIP commit of the ThinkPad Fable worker's
  uncommitted state, with no bake, gate or capture run. It contains `ComplexRule`, the `complex` flag in regions.json, a census and a
  ratchet. Its ticket and decisions are in FIX.537 and the hand-over note is
  `storage-notes/coordinator/BLUE-MOUNTAINS-HANDOVER-2026-11-15.md`.

## What the rooms say (the survey, 2026-11-15)

236 rooms read: 105 city, 126 mines and 5 escape route. 43 legendhome rooms were skipped.

**The "outside" is built inside.** Trader's Way is an avenue "modelled in the style of Elves and Men". Shopfronts line its sides,
"bright outdoor scenes" are painted between them, and "a bright blue sky dotted with puffy white clouds" is painted on the ceiling
"high above". The mountains are three towers in the great cavern Gabil Felak, "cleverly crafted to look like mountains":
- Zirakzigil: grey with a silver peak. It holds the scouts' guild, with a second floor.
- Barazinbar: red sides and a snowy tip, "like a tooth". It holds the warriors' guild, with its war library on a second floor.
- Bundushathur: grey and snowy. It holds the rangers' guild.

The pool Zaram Durinul copies the Mirrormere: "the ground slopes gently down to a wide clear pool".

**The real outdoors** is A Small Park on a promontory "several hundred feet above the ground", with the mountains towering to the
west and the Nan Duin in view to the east, and A Big Pond beside it. Light and air come in through shafts:
- Gabil Tumundum: "rectangular openings in the rock above", with birdsong.
- Vubur's Inn: round holes in its ceiling.
- The Ironworks: "near the top of the mountain", with large ventilation shafts.
- The mines' Climbing Passage: a narrow shaft of fresh air.

**The levels, top to bottom:**
1. **Gate level,** "the topmost level opening on the outside world". It holds the walkway and the iron doors, the Entrance Hall with
   busts of Dáin I and Thrór, and the Entranceway with its benches, fountain and clock. Then come Trader's Way and its shops, the inn,
   the park and the pond. At the south end are Gabil Tumundum, whose south wall was broken open into a tunnel, the guard post
   Barakun-dum and the fenced mine shaft.
2. **Homes.** Fortune's Delving is "the first mineshaft that led down to what is now the second level", now a ceremonial staircase.
   The Broad Tunnel "delves slowly down" to Dum Khazdul, a plain street lined with apartment doors. Its eastern stretch has "no wall
   to the north, only an opening into an enormous cavern". It "descends slightly" westward into a grand hall of "hundreds of Dwarven
   apartments" with balconies rising into the dark. The Ironworks are up a stair from its south arm.
3. **Gabil Felak,** the great cavern. Its ceiling is "lost in darkness", and its floor is about 50 ft below the homes gallery: "Fifty
   feet or so above you there is a large opening in the south wall". The spiral stair, "some fifty feet up and down", leads from
   the street down to the floor. The three towers stand in the middle, the pool lies east of them, and the locksmith is in the
   north-east corner. West of the cavern, a tunnel for a silver vein leads to the marble new homes quarter. From the east edge, a
   majestic entranceway with a statue leads down.
4. **Lower city,** "the lowest level of the city", where business and government begin. Kizdin Crafts is a long, gently sloping
   workshop street. East of it lie the Hall of Axes with the weapon and armour smiths, an inn "growing tall into the rock" with
   terraces, the tavern, the temple of Mahal, the Hall of the Dead, King Thorin II's throne hall, the records room, the Hall of Rubies
   and the Hall of Dwarves. The temple is a natural cavern whose stalactites have gem tips and whose stalagmites are carved into
   statues of Mahal. The Hall of the Dead "slopes down into the mountain". Felak-Azan slopes south and down to an unfinished home site.
5. **The mines,** "beneath the Dwarven Homes". The way in is the shaft at the guard post: ladders down two flights, with a ledge
   halfway that opens onto a rock grinder and Theddin's smithy. Across the mines:
   - North-west: old dwarven transport tunnels, and a muralled corridor leading to Thrain's Anvil, a forgotten workshop.
   - Middle: abandoned mines and a crumbling incline.
   - South-west: natural fissures and flint passages.
   - South: damp caverns with fungi, a dark underground lake, flooded caves and a chute.
   - South edge: the spider lair.
   - East: the working mine, "bearing closer to the east side of the mountain". From there a circular cavern's stair and a wooden
     platform lead through a hidden door onto the Escape Route. It is a natural fissure that climbs to Thrain's Escape, then through
     a heavy hidden door into a small mine whose ladder comes up in the foothills beside the main trail.
   - Relief: an incline steep enough to crawl, a passage climbing from black rock into blue, a "perilous slope" down, and the lake at
     the bottom.

**MUME contradicts itself on one point.** Outside, you walk down a marble staircase from the foot of a hill to reach the gate. Yet
one turn of the avenue later, the park stands hundreds of feet above the valley. A ledge out on the mountain face above the gate
would satisfy both texts.

## Today's game against the text (layout dumped 2026-11-15, main 0e093fea0)

- **What matches:** the levels stack in the stated order. The space is `space:the-dwarven-halls-of-the-blue-mountains`, a portal
  whose front is 86 to 85, with storeys 0 for the gate level, −1 for the homes and the cavern, −2 for the lower city and −3 for
  Felak-Azan. The towers and the pool stand where the cavern rooms place them. The Ironworks stand above the street. The park and
  pond have open sky. The legendhomes are 10 spaces of their own.
- **The cavern is on the homes' storey.** In the game, Gabil Felak is on storey −1 together with Dum Khazdul. The top of the spiral
  (48) is lifted to storey 0, so the stair climbs from the street and comes back down to the same storey. The text wants the cavern
  floor one storey down, with the street's west end sloping down into it. This conflicts with MAPEDIT.176 (the user, 2026-10-31,
  moved 48 up and north) and touches MAPEDIT.798 (rooms 50, 97313 and 97325–97328 one north) and FIX.501 (lost hand positions of
  48 and 18059). The user decides.
- **The sculpted mountains are not built.** The towers are plain cavern rooms. The bake's records list "grey mount with silver peak"
  as missing and "miniature mountain" as a generic stand-in. The painted sky over Trader's Way is read but held back. This is where
  the special-objects instruments come in: special models placed in a room that owns its own sides.
- **The mines are detached from the city.** The game builds them as `space:old-mine`, a child of `space:escape-route`, entered
  through the Escape Route and laid out at MMapper's spot about 40 cells west. The shaft from the guard post (36 to 35 to 17647)
  becomes a long jump between places, and 113 of the 126 rooms sit on one storey. The text has them directly under the homes and
  climbing and falling inside.
- **The park has no cliff.** The halls space is laid out level, so the park has open sky but no promontory under it and no view
  down to the Nan Duin.
- **Trader's Way has mixed ceilings.** One avenue is partly "underground" and partly "roofed" (41, 39 against 81, 75 and others),
  along with the walkway and barracks.
- **The rooms are mostly outside their area.** Only 18 of the 279 rooms carry MMapper's area "the Blue Mountains"; the rest, the
  mines included, carry none. The readings' own area, `blue-mountains` in `data/world/room_records`, covers 225 rooms. Any rule
  keyed on `catalogue.field(id, "area")` misses most of the place. This is why FIX.537's `complex` flag as written would reach
  almost nothing: its `area_patch` is MMapper's area. It needs one membership answer for the place first, an instrument.

## The dressing (FIX.537, folded in)

The worker's findings (Fable, unverified; decided by Fable 2026-11-15, the user may overturn):
- 33 of 225 walled rooms are a real natural cave system and stay cave as one block: 120037, 120052–120057, 120087–120099,
  120132–120148, and 35. Their words are "natural" and "no signs of any Dwarven activity". The other 192 are dwarven.
- The patchwork had three causes:
  - 19 rooms took the rough-stone look, 12 of them, 66 among them, only from a neighbour's "rough walls" spread by `how: building`.
  - Stated rock walls dropped the kit despite "excavated with utmost skill" (17648) or "carved with utmost precision" (120082).
  - Natural passages with "stone walls" were drawn in the plain dungeon kit (120055, 120091, 120134, 120139, 120140, 120144, 120148).
- Words of work win (`complex_rule.WORKED_WORDS`). An abandoned mine is the kit ruined, still the complex's. Rock floors become the
  kit's paving.
- 66 Zaram Durinul (MAPEDIT.800) has exits on all four sides. Its west wall belongs to the tower Zirakzigil, and it looked wrong
  only because it took the rough look.

## Related open tickets

These are to be done with this one or settled by it:
- **The halls themselves:** MAPEDIT.797 (dwarven archways sink a storey, at 97311), MAPEDIT.798 (Dum Khazdul rooms one north),
  MAPEDIT.800 (66 Zaram Durinul's archway and wall), MAPEDIT.801 (68, an archway without walls), MAPEDIT.174 and MAPEDIT.175
  (stalagmites carved into statues, in the temple and every room of the halls), MAPEDIT.183 (legendhome rooms at 102655 belong to
  the complex), FEAT.61 (dwarven props for the halls), FIX.501 (hand positions of 48 and 18059), FIX.524 (mine shaft at 518 drawn as
  a black square), MAPEDIT.104 (the halls' ways in as Portals).
- **The gate and the mountain outside:** MAPEDIT.162, MAPEDIT.177, MAPEDIT.330, MAPEDIT.752, FEAT.173 (snow on the peaks behind
  the gate), MAPEDIT.194 (the #543 area).
- **The instruments they wait for:** the "Special objects" session's topic (FEAT.271, FEAT.230, FEAT.255, FEAT.216, FEAT.200) and
  the "Land and skins" session's topic.

## Acceptance

Draft, to be confirmed when work resumes:
- One membership answer for the place covers every public room of the halls and mines, not MMapper's 18. Every rule (dressing,
  culture, region) reads it.
- Every walled room wears the dwarven kit, whole or ruined by its own words, or the natural cave rock where its own words or type
  say so. There is no third look, and neither "rough" walls nor a neighbour's look switches a room (FIX.537).
- Gabil Felak's floor lies below the homes gallery. From the gallery's open north side you look down into it, and the spiral leads
  down, not up and back. The user decides against MAPEDIT.176.
- The three towers stand as sculpted mountains with their colours (grey and silver, red with a snowy tooth tip, grey and snowy).
  Each holds its guild room, two of them a second floor, and the pool lies among them.
- Trader's Way reads as one avenue under one painted-sky ceiling, with shopfronts in its walls.
- The park stands on a promontory with open sky, out on the mountain face.
- The mines lie under the city, entered by the shaft at the guard post. Their relief follows the words, with the lake lowest, and
  the Escape Route climbs out to the foothills by 518.

## Validation

Per step, when resumed: `tools/preview_bake.sh` of what the step touches with one capture, against the survey's level plans and
quotes. Then `tools/quick_gate.sh` and `tools/handover_check.sh`. `tools/space_dump.gd --all`, filtered to these rooms, compares
storeys before and after.

## Layout step (2026-11-24 to 2026-11-29, feat/bm-halls-layout)

The user, 2026-11-23: "Blue mountains is everything behind the entrance"; the mines stay their own instance and get no work. The plan:
indemma-knowledge readings/blue-mountains-halls-2026-11-15/levels-and-room-size-2026-11-24.md, and the plan page.

- **Gabil Felak one storey under the homes street** (the user, 2026-11-24: "Let me check. If the layout suggest so - let it be"; the
  exits and words decided it): the cavern, the mountains' ground floors, the grand apartment hall and the west quarter at -2, the lower
  city at -3, Felak-Azan at -4; the spiral goes straight down from the street. MAPEDIT.176's and MAPEDIT.569's lifted stair top and
  the street's slope are replaced; MAPEDIT.798's positions are kept.
- **Size by rooms, not scale** (ADR 0089, 0157; the user, 2026-11-28: "we should always try to solve size with well size. Scale is
  last resort"): the grand apartment hall 4 x 4 cells; Gabil Felak's 4 x 3 rooms at 2 x 2 each, the space round it stretched evenly
  on its storey and those under it (west 2, east 2, north 3 cells), so every room that met still meets and every way up or down
  stands over its room. The lower city's three middle rows grow twice as long north to south. PZ.gabil-felak left the play zones.
- One spec, `tools/place_by_hand/bm-halls-levels.json`. space_dump: 110 rooms, no way left as a line; the Walkway 85 and the front
  Portal untouched (the gate is the Coordinator's MAPEDIT.330).
- Trials: 1128f and 1128i on the laptop (storage/bm-halls/trial-1128f, trial-1128i), the before tour of 2026-11-24
  (storage/bm-halls/tour-2026-11-24). **The user, 2026-11-29, after both trials: "Blue mountains is ok, i guess".**

Seen in the trials, all already on main, each its own record: the mixed ceilings of the cavern (FIX.691); the pool drawn as a pale
patch (FIX.692); one wall dressing (FIX.537, the user, 2026-11-29: the great cavern in rough natural rock as its words say, the rest
dwarven); the spiral's top and base without a stair (SpiralStair applies only to the Endless Stair's middle rooms); the rock-block
stair in the mountains (a ways-stage look item); the street's north side over the cavern drawn as a wall (an instance draws one storey;
a lower storey seen through an open side is a missing tool); the mountains themselves (no models yet).

## Handoff / resume

Updated: 2026-11-30 (Europe)
Commit: mountains, ceilings and floor code landed in s1130i (b070f4bae); feat/bm-furnish-285 @ 4f9b74aa4 and
  fix/smooth-cave-floors-537 @ 21317c189 are with the coordinator; feat/bm-props2-285 is pushed, not handed over.
Implemented: the layout step (s1128n, 9420ca4bf); the mountains; on feat/bm-props2-285 the 50 hall pieces, six murals, room lines, the
  curator skill and its two tools.
Validation: 23 pictures of the landed halls, judged by the user on 2026-11-30:
  - The cavern needs one floor and one high ceiling, around the towers too ("one and the same floor and one and the same ceiling. High
    one"; 61: "whose ceiling is lost in darkness", "the floor is perfectly smooth"). Rooms 61-64 and 66-68 have ceiling_rise 20 and
    natural masonry; tower rooms 71, 72 and 119449 have neither. A lead, not a proven cause; the instance spaces did not clear the blocks.
  - Stalagmites stand as an ensemble or not at all. Felak Mahal (22, 25) is a "giant natural cavern" whose stalagmites are "carved
    masterfully into statues depicting Mahal"; it draws plain stalagmites in a built hall, and the slate shrine floor is in doubt.
  - The painted sky is good but sparse. All six Trader's Way rooms (39-42, 75, 81) have the same words; the outdoor scenes belong in all
    six. No room there names trees (17652, the park, does). Work out per hall or street what holds everywhere though said once.
  - The Kizdin Crafts tracery is nice but does not tile.
  - Not the user's: the new floor kinds never showed, because readings_materials.json was not regenerated (FEAT.420).
Next action: on feat/bm-props2-285, import the round 4 models, push the props and murals packs and merge main. Then trace the cavern's
  blocks before editing, show the user the per-place list, fix the points above, take pictures, gate and hand over.
Blockers / unverified: the causes of the black blocks and the tracery seams; whether suppress, flag sets and new looks show without a
  bake (pinned hand lines do); FEAT.430 was asked of the coordinator, no owner confirmed.

## Branch notes 2026-12-16 (branch cleanup)

Notes from branch feat/torch-lights copied 2026-12-16; branch deleted. Its code (WIP FireLights pool, src/runtime/render/fire_lights.gd, 6 flickering lights) is superseded by FEAT.610 (carried_light.gd, map_lighting.gd warm pools for torches, campfires and lanterns). What follows is the ticket text and the user's words the branch held, as of 2026-12-01; paths and states are of that day. The nine requested model rows below are not in docs/model-requests.md on main (the branch had them; two others, bm-loom and the bm-mountain landmarks, are on main already).

```
Waits on model: module:bm-knotwork-frieze, module:bm-pillar-knot-band, module:bm-relief-panel (the user 2026-12-01, agreed: "A dwarven
  set of the knotwork frieze, the pillar bands and recessed relief panels. This changes the most for the least work: every hall gets it
  at once"), prop:bm-reflecting-pool, prop:bm-gem-tapestry, prop:bm-dwarven-shopfront, prop:bm-dwarven-lamp-post.
State 2026-12-01 (parked for the rename hold, feat/torch-lights): FireLights pool built (src/runtime/render/fire_lights.gd: 6 flickering
  lights at the fires nearest the character, shadows on the 2 nearest on Forward+), wall lantern and gem chandelier burn candles; not yet
  captured, perf-measured or gated. Review notes: <storage>/bm-halls/review-1201/FINDINGS.md. Next: capture review-1201 (main) and
  torch-1201 (this branch) one after the other, pair them with the concepts for the user; find why the stone jewel trees draw black;
  perf before/after; gate and hand over. Then the picture batch for the requested rows above, and the room-by-room prop groups.
The user on the gallery, 2026-12-01: "I liked this rough hewn ceiling on your second screenshot. Ours is boring compared to it.
  Everywhere where you added aome detail, it looks better. The stone trees look bad though, do they? We probably need a kind of
  \"fake lowpoly\" tree, as the dwarves would do it. Also, where are the \"side\" columns? And the same ceiling holding bars or how are
  they called? This old archways look silly and out of position."
  -> great halls: rough-hewn rock between carved stone ribs (the S4 concept), the ribs landing on wall pilasters ("side columns")
  at a steady spacing, generated in code (room_ceiling HEWN ribs + a pilaster piece), no Meshy; stone tree redone faceted
  (prop:bm-faceted-stone-tree); the 15 word archways get a dwarven arch (prop:bm-dwarven-archway), placed on their openings.
The user, 2026-12-01: "Mist of the rendered images had higher ceiling btw" -> the great halls get height: a `ceiling_rise` hand
  value per hall (the knob the statue halls use, 12 rooms at 20) where no room stands over it; under a storey the vault is held
  down (room_ceiling STOREY_GAP), so those halls need a map look (storeys) first, room by room.
State 2026-12-01 evening (feat/torch-lights, before a compaction): gallery sent (<storage>/bm-halls/review-1201/gallery, findings in
  FINDINGS.md there); a Fable review of prop placing and allocation runs read-only, its report lands in
  <storage>/advice-2026-12-01-props/REVIEW.md. Next, in order: (1) great-hall ceilings in room_ceiling.gd: rough-hewn panels
  between the existing vault ribs (build_vault/add_springing_ribs ~1698-1860), pilasters under each rib down the walls, and a
  ceiling_rise per hall where no room stands over it (list the capped halls for the user); (2) hide the mossy `archway` in the 15
  BM rooms until prop:bm-dwarven-archway exists; (3) stone tree texture seams (dilate islands) or wait for the faceted tree;
  (4) brighter FireLights + pillar torches; (5) one picture round, perf before/after, gate, PLEASE LAND. Then the picture batch
  for the requested rows.
The user, 2026-12-01: "I dont like that the mountains in BM fully disappear, when you enter them. :(" Asked (cut-open model /
  see-through ghost / hole toward the camera), the user: "I'd say remove the \"lid\" and make walls semi transparent" -> while
  the character is inside a mountain (WindowRoofs.update_shells), the mountain is not hidden: its part above the character's
  storey ceiling is cut away and the rest drawn semi-transparent.
```

Model request rows (verbatim from the branch's docs/model-requests.md, status requested):

| `module:bm-knotwork-frieze` | a dwarven knotwork frieze band under the vault, tiling along every wall of the Blue Mountains halls (the user 2026-12-01, agreed: "A dwarven set of the knotwork frieze, the pillar bands and recessed relief panels. This changes the most for the least work: every hall gets it at once"; concepts S1-S5, L1-L7) | FEAT.285 review 2026-12-01; Blue Mountains session | P2 | requested | none yet | module 2k / 4k |
| `module:bm-pillar-knot-band` | a carved knotwork band ringing the square dwarven pillar (bm-square-pillar) at base and capital, every Blue Mountains hall pillar (same ask) | FEAT.285 review 2026-12-01; Blue Mountains session | P2 | requested | none yet | module 1k / 2k |
| `module:bm-relief-panel` | recessed relief panels between pillars, 3 variants (dwarf smith at an anvil, dwarf lords, mountains and knotwork border), every Blue Mountains hall wall (same ask) | FEAT.285 review 2026-12-01; Blue Mountains session | P2 | requested | none yet | module 3k / 4k |
| `prop:bm-reflecting-pool` | the great reflecting pool among the three mountains, Gabil Felak 62 (concept L1; the user 2026-12-01: "We miss the great pool near the mountains"; not in the words): a carved stone rim, low, the water a surface | FEAT.285 review 2026-12-01; Blue Mountains session | P2 | requested | none yet | prop 3k / 4k |
| `prop:bm-gem-tapestry` | tapestries of semi-precious stones showing dwarven lords with ruby eyes, Felak Uzbadul 27 ("The walls are covered in tapestries of semi-precious stones, forming rock paintings of Dwarven lords and heros, their eyes shining rubies") | FEAT.285 review 2026-12-01; Blue Mountains session | P2 | requested | none yet | prop 2k / 4k |
| `prop:bm-dwarven-shopfront` | a dwarven shopfront with awning and hanging sign, Trader's Way 39-42, 75, 81 ("To the sides are shops selling all sorts of goods"; concept L2) | FEAT.285 review 2026-12-01; Blue Mountains session | P2 | requested | none yet | prop 4k / 6k |
| `prop:bm-dwarven-lamp-post` | a dwarven iron lamp post on a carved stone base, Gabil Felak 62 round the pool, Felak Khazad 104031 along the avenue (concepts L1, S5) | FEAT.285 review 2026-12-01; Blue Mountains session | P3 | requested | none yet | prop 2k / 4k |
| `prop:bm-faceted-stone-tree` | a stone tree as dwarves would carve it, "fake lowpoly": a faceted trunk and a crown of flat cut planes, grey stone, jewel fruit as cut gems hanging from it, ~7 m; Felak Khazad 104031 avenue ("lined with trees of stone ... fruit carved from fine opals, sapphires, diamonds"; the user 2026-12-01: "We probably need a kind of \"fake lowpoly\" tree, as the dwarves would do it") | FEAT.285 review 2026-12-01; Blue Mountains session | P2 | requested | none yet | prop 2k / 4k |
| `prop:bm-dwarven-archway` | a dwarven doorway arch of dressed grey stone with a knotwork band and square jambs, for the 15 archways the Blue Mountains rooms' words name (today the mossy pointed arch, the user 2026-12-01: "This old archways look silly and out of position") | FEAT.285 review 2026-12-01; Blue Mountains session | P2 | requested | none yet | prop 2k / 4k |

## Blue Mountains prototype, 2026-12-21

House Kit prototype feat/kit-fornost-wear-1221 through e4ee018c97 fits full, half and attached-column walls within measured panels, adds rib supports, stepped columns, friezes and material-specific pillars, and corrects stone overhang. Existing doors, niches, gates, corners and extensions remain. Pending Arch visit with kit-blue-1221.views for workshop 5, hall 38, 97325–28, 119446 and 39. No release claim.

## State and study 2026-12-23

Resumed by the session Blue Mountains. State against main: <storage>/topics/feat-285/STATE-1223.md. Kit study of 105 rooms (API batch, 2.28 dollars): indemma-knowledge branch reading/blue-mountains-looks-1223, readings/blue-mountains-kit-2026-12-23. Plan proposed to the user, not decided: <storage>/topics/feat-285/PLAN-1223.md (step 1: the Hall of Rubies 30-33 as proof of side columns, ribs, rough-hewn ceiling and height). Nothing built yet.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted caves list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
