---
id: "FEAT.200"
kind: "feature"
status: "done"
priority: "P1"
area: "geometry/landmarks"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.200 — Settlements: cities and villages as icons that own their walls, gates and entrances; one classification of cities, villages, miniatures and instances; how to place them (Rivendell first)

Area: bake (layout, sides, landmarks), runtime (icons, miniatures, instances), models
Depends on: research step 1 first; FEAT.137 (landmarks registry), FEAT.152 (lore study), FEAT.177 (village way in), FEAT.178 (models wanted)
Owner: ThinkPad (laptop session), research step

## Goal and scope

The user, 2026-11-05, during the room sides look (FEAT.67): "We will have to do something very special about the city
icons later on. The rule however has to be: the walls and gates and entrances are drawn by the city itself. Not 100%
sure about paths, but the walls are for sure on the icon or miniature." Then: "Do we have a ticket for that? For city
and village icons? Names? Some plans and separation in cities, villages, miniatures and instances? Models needed? We
need to research how to place the cities, most complicated case being Rivendell."

Standing rule (already applied in FEAT.67): side pieces put nothing on a city's sides; the old side builders stand down
there; until a city's icon draws its wall, those sides look open.

No single ticket held this; parts are spread over FEAT.137 (registry, instances "overhaul", Rivendell as P9's first
case), FEAT.152 (icon decisions per place in the lore study), FEAT.177 (a village's way in with a village icon),
FEAT.178 (models wanted), FEAT.116 (town houses scale), the decisions page's "Directions, miniatures and instances".

### Step 1 — research (ThinkPad), a proposal, no code
In indemma-knowledge/proposals/settlements-2026-11-05/:
1. **Census and classes.** Every settlement on the map (MMapper areas, landmark registry, CITY sector rooms, local
   spaces): city, town, village, hamlet, fortress, ruin-town, elf haven. Per class: how it is shown zoomed out (icon),
   near (miniature, instance, open rooms on the land), what owns the boundary (walls, palisade, hedge, gates,
   entrances), and the names (map label, region). A table of all of them with today's display and the proposed one.
2. **Separation rule.** When a place is a miniature, an instance, or rooms on the land, and how the icon relates to each
   (the shell over a miniature; the instance's warp point at the icon, FEAT.137 2026-10-28). Reconcile with the
   decisions page; list conflicts for the user.
3. **Placement.** How a city's icon/footprint is placed on the world land (anchor, size against its rooms' box, the land
   levelled or shaped under it, rivers and roads reaching its gates, paths: open question for the user).
   **Rivendell as the hardest case:** the deep valley (FEAT.137: 90-140 units against two drawn storeys), the Bruinen
   and the ford, the approach paths, the house as instance vs miniature, where the warp point sits; then 2-3 other
   hard cases (e.g. a walled city on a river, a hill fort, Bree with its hedge and dike).
4. **Models needed.** Per class and per named place: icon models, wall/gate/palisade kits, merged into FEAT.178's list.
5. **Slices** for building it (bake/runtime/models), each landable alone, with workers and rough time.

Decisions go to the user before any code.

## Acceptance (step 1)

- The proposal with the census table, the separation rule, the placement method with Rivendell worked through, the
  models list, and the slices; the user's decisions recorded here.

## Follow-ups

- FEAT.201: the palisade ring on a miniature's footprint (the 12998 village), P2.
- FEAT.202: the Dunlending hut look for INDOORS rooms (round hut, not box shell and hip roof), P2.

## Order against the house kit (2026-12-17)

The user, 2026-12-17: "Possibly, align with the house kit topic? May be some of the tickets only make sense afterwards?"
Split by that: the terrain part goes on now, the settlement part waits. Now: Bree hill (the long gentle grassy rise from the town to a top far off
with a steep back, the verdict on the s1129g pictures below) and the Rivendell valley, land and heights only, coordinated with FIX.798's
owner. After the house kit (FEAT.633: Bree pilot stage 6, buildings stage 8, walls and rings stage 10): the icons'
walls, gates, houses and rings, which the kit will own.

## Handoff / resume
- 2026-11-05: written by the desktop coordinator at the user's request; assigned to the ThinkPad after its rivers work
  (FEAT.197) lands and FIX.372, or as it sees fit with the user.

## Verdict on the s1129g pictures (2026-11-29, Cities Icons; storage/tmp/shots-s1129g, main f5d0a4581)

Bree landed (gem.bree, the hedge and dike ring, LH.5 round 7, the street heights inside, buildings on their streets).
- PASS, to the user: the West-gate (117097-eyes90): two stone gate towers with a timber gallery set in the laid hedge, the
  hedge running off both ways; the town from the east road (117063-eyes270): stone and timber Bree houses behind the hedge,
  the gatehouse beyond. Tharbad's control (11602-eyes0) is unchanged.
- FAIL, back to fixing: Bree-hill. It reads as a small bare grey rock knob right north of the town (118170-play, bottom
  middle; bree-wide-from-SW: a dark grey patch north of the icon), not as the long gentle grassy rise from the town to a
  top far off with a steep back the user asked for; from the wide views the town sits on flat farmland. Both gates are
  flanked by bare grey-brown earth slopes (117097-eyes90, 117063-eyes270). Cause (measured): the cells round Bree are
  nearly all room plates the summit never raises (the roads 117097 and 117063 at about 4.9, the pipe-weed field's sixteen
  rooms at 9.25, 118170 and 118088, gem.bree's bed), so the hill only has the free strip of cell (213,-77) to stand on and
  the face kinds paint that short steep lump as rock. A hill that big needs the rooms on it to climb with it (heights for
  118170, 118088 and the pipe-weed miniature on its flank) or more free land: the user's call, given the hill was lowered
  twice on 10-30.
- Inside (117094, 117064, 117672, 117707 eyes): streets and houses stand together (no house below its street), but the
  street views do not show the climb readably; 117707-eyes180 has a slanted roof slab hanging in the air over the wall at
  the right (to check: a raised house's kit roof). The plain kit houses on sand are the instance's look from before.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
