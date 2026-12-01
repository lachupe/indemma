---
id: "FEAT.301"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.301 — Zone overview maps for underground places: a section and level plans, with depth and polish

Type: research, then prototype
Area: map/overview
Depends on: none
Owner: unassigned
Branch / worktree: when assigned

## Goal and scope

The user, 2026-11-16, about the drawings made for the Blue Mountains room-text survey (FEAT.285; the page "Dwarven Halls of
Ered Luin", https://claude.ai/artifact/5FBJ8dauaoGKFic6JqQpvY, private to the user): "I liked the view your neighbour session
provided for the blue mountains. A little bit improved, may be a bit of 3d and glamour and it would be a great overview map
for the zone. Imagine something like that for warrens, noc, abr troll caves and especially moria."

What those drawings were: (a) one **section** of the whole place, the levels stacked in the order the room texts give, with
the stairs, shafts and the escape route between them and the big spaces drawn as spaces (the cavern with its three sculpted
mountains and pool); (b) one **plan per level** on the map's own room grid: a square per room coloured by what the room is
(gate, street, homes, cavern, guild, shop, works, civic, open sky), lines for exits (dashed doors, dotted hidden doors), marks
for ways up and down, names on the important rooms; (c) the same for the mines, coloured by character (worked, abandoned,
natural, wet, water, lair, escape).

The wish: an overview map of an underground zone in that manner, in the game, with some depth and polish, for places
that are hard to hold in the head: the Blue Mountains halls, the Warrens, the new orc caves (NOC), the troll caves (ABR) and
above all Moria.

Step 1, research (a note in this ticket, no code landed):
1. What the game has today for looking at a place from afar (the overview and nearby views, the minimap, miniatures of
   towns, the far "area view" with labels by importance) and why none of them reads an underground place with levels.
2. What data exists per zone to draw from without hand work: the room grid and storeys of each place (instances / local
   spaces), exits with doors and hidden doors, ways up and down, room names, terrain, the readings (room kinds, size words,
   ceilings), same-name room groups (halls). What is missing for the colours ("what the room is") and how it could be read.
3. How levels are known. In the Blue Mountains survey they came from the room texts. Moria is over a thousand joined
   rooms that MMapper keeps on one level: say how its levels and regions could be told apart (ways up and down, names,
   the game's own storeys).
4. Three ways to show it, one sketch or picture each for the Blue Mountains (where the hand drawing is the reference):
   (a) a drawn 2D sheet generated from data: section plus level plans, as the survey page;
   (b) an "exploded" 3D view: the level plans as floating plates stacked in space with stairs and shafts between them,
       turned and zoomed with the orbit camera, the current level lit and the others dimmed;
   (c) the real place seen from outside with rock cut away, using the miniature machinery.
5. Rules it must keep: Discovery (only what the character has seen, if Discovery mode is on); "you are here"; names of the
   important rooms by importance; hidden doors only when known.

Step 2: a prototype of the chosen way for the Blue Mountains halls, then the same on Moria as the hard case. The user
chooses on pictures. Only then build tickets.

Out of scope: outdoor zones (the land already reads from above); changing the minimap; the FEAT.285 rebuild of the halls.

## Acceptance

- The research note with the three sketches, readable without the code, and a clear statement of what data is missing.
- A prototype picture of the Blue Mountains halls that a player recognises beside the survey's hand drawing: four levels in
  order, the great cavern as one space, the mines below, the ways between them.
- A prototype picture of Moria that shows its regions and levels apart, or a plain statement of why the data cannot give it.
- Rule for whatever is built: every room on the overview is where the map has it; nothing is drawn that the data does not
  hold (no invented halls).

## Validation

- Pictures only at this stage (off-screen, Light job); no gate for the research step.

## Decisions and evidence

- The reference is hand-made from a reading of 236 rooms; an in-game overview must come from data, so the reading that
  gives "what the room is" is the real cost. Check the knowledge repository (indemma-knowledge) for what the reading runs
  already hold before proposing a new one.
- Related: FEAT.285 (the halls as one place, parked), FEAT.104 (scale classes underground: halls and great caverns),
  FEAT.293 (third person indoors).
- Moria's size (1,128 joined rooms, 55 x 96 cells, one MMapper level) is from the scale study of 2026-10-23.

## Handoff / resume

Updated: 2026-11-16 CET
Commit: none (ticket only)
Implemented: nothing
Validation: none
Next action: the research note; low urgency, after the camera and dial tickets
Blockers / unverified: how Moria's levels can be derived
