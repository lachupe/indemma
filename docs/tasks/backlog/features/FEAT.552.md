---
id: "FEAT.552"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "2b637edee775 2026-12-09"
closed: "2026-12-10"
---

# FEAT.552 — Room acoustics: the listener's room gives every world sound its echo (halls, caves, stairwells, small rooms, open land, forest)
## Goal and scope

Parent: [FEAT.454](FEAT.454.md). The user, 2026-12-06 (verbatim): "Footstepps in halls with echo for example too?"

The room the listener stands in sets the echo of every world sound heard there: footsteps (FEAT.550), blows and voices
(FEAT.532, FEAT.551), room-word sounds (FEAT.531), command sounds. One acoustic class per room, from facts the client
already has: its size (the layout's rectangle and storey height), roofed or open (RoomSky), under rock (caves, mines,
delvings), stone or wood (the room's kit and materials), and the Space it belongs to:
- great hall, temple, throne room: long, bright stone reverb;
- cave, mine, delving: long, dark, wet reverb with early echoes;
- stairwell, tower, corridor: short slap echo;
- small room, house, inn: short, warm, close;
- forest: soft, diffuse, little tail;
- open land, plains, water: dry, almost none;
- mountain pass, cliff, gorge: a distinct far echo.
How: one reverb on a send bus (the World sounds and Ambience points send to it; music and notices never), its parameters
moved smoothly (about 0.5 s) to the class of the listener's room; the bed stays dry (its recording carries its own
space). A sound in another room keeps the listener's room's echo (no per-source acoustics now; Fable review 4: no door
or wall muffle now).

Fact and owner: new: sound.acoustics (which acoustic class a room has), one owner in src/runtime/audio/ reading the
room's size, sky, rock, kit and Space; drawn check in the branch.

## Acceptance

- Footsteps and blows in a great stone hall ring with a long echo; in a cave they echo dark and wet; on open land they are dry.
- Moving from a hall into a small room changes the echo smoothly, never with a jump or a click.
- Rule tests on made rooms (size, sky, rock, kit) for the class; no test reads a real room's class.

## Validation

Rule tests under the dummy audio driver; quick_gate; the user listens.

## Decisions and evidence

Proposed by the Sound session 2026-12-06 in answer to the user. With or after FEAT.550's footsteps (they show it best);
the class rule may also serve the beds' indoor choice (BedChoice) — one owner, read by both, if so.

## Built (feat/echo-552, 2026-12-09)

The user, 2026-12-09 (verbatim): "We need sounds for skills, for riding, for walking (on different terrain), echo for
that etc."

- `RoomAcoustics` (fact `sound.acoustics`): the listener's room has one of seven classes (open, forest, gorge,
  street, room, hall, cave) from its terrain, its sky and its Space's family and room count; each class is a row of
  `data/audio/acoustics.json`; one reverb on the World bus glides to it in 0.5 s. Fights, spells, voices and steps
  echo; music, beds and notices do not.
- Decided by Fable: the reverb sits on the World bus itself, not on a send bus (Godot sends a bus whole, and a wet
  mix on the bus does the same with one effect); the room-word point sounds stay dry for now, since they share the
  Ambience bus with the beds; a hall is a roofed Space of four rooms or more (a room has no size of its own, the
  grid cell is one size); the stairwell and corridor class is the city street's short slap.
- Not built: stone against wood (the kit), per-source acoustics, door and wall muffle. The numbers are Fable's by
  description: the user's listen in game tunes them in the table.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.532's base; with FEAT.550 step 1
Blockers / unverified: none

### Closed on the user's word (2026-12-09)

The user: "You can close sound tickets, i will be testing in the game later" and, to the Coordinator: "sounds tickets: close them, i will raise fix if needed".
