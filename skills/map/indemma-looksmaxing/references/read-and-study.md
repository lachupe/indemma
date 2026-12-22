# Steps 1-3: read the place, a new layout, the inside

Read when steps 1-3 start. Everything here goes into the knowledge folder `readings/<place>-<date>/`.

## 1. Read the place

- Every room of the place's space(s) (`data/overlays/layout_hand.json`, the space's `add`) and every room one or two
  exits outside it, in walking order from the main way in: name, terrain, exits with doors, the whole description, the
  contents (mobs, objects). `data/map/rooms/*.txt` keys rooms as `mume:<id>`, the map XML by number.
- Note the user's own words about the place (tickets, ADR, evidence lines of the space) first; they win over the text.
- Pull new requests first (skill indemma-intake-requests), then list EVERY open ticket on the place and its neighbours: the
  MAPEDITs and FIXes whose rooms (keys, map ids or names) fall in a box round the place, the lower floors and cellars
  included. Each becomes a row of the run's work list and is finished in it, not left for later (the user, 2026-12-10:
  "Check all mapedits in the area", "Please, finish all open points"); an answered question in a ticket is a decision.
- Write `README.md`: the outside as the neighbours see it (quote per room), rooms by size (large, middle, small, with
  the words that say so: "enormous", "small", "high ceiling lost in the gloom"), the props each text names, the way the
  place was built and by whom, and what the model must show.

## 2. A new layout from the words, compared with today's

- Draw the place fresh from the descriptions alone, not from today's game layout: which room is above, beside or
  behind which, their sizes, where light and air come from ("a draught of cold air from the south"), what collapsed or
  joins what (the far sides of one rubble, a stair that drops "about ten steps" into darkness).
- Then compare it with the game's layout (the hand layer and the map grid): every room that is too small, too big,
  in the wrong place, on the wrong level, or joined wrongly. Exit directions stay hard (`layout-exit-directions-hard`);
  sizes and positions are free.
- Write `layout.md`: the new plan (an ASCII or SVG plan per level, a cross-section for stacked places) and a numbered
  list of proposed fixes, each with its quote. A proposal that makes a visible change goes to the user before step 5.

### Connect facts before choosing assets

- Read across rooms and scales. For every defining relationship record the evidence, what it implies
  on screen, which system draws it, the gap, the ticket and the view or walk that would prove it.
- Sketch the terrain section and sightlines. Follow the outside miniature through every approach to the
  full-size streets and interiors. Compare the actual bake and runtime owner with the study. A plan or
  mesh that exists on disk may never be selected.
- Example. A rising hillside and two homes dug into it imply one landform, separate working entrances
  and a believable view looking back downhill. Check the direction of the climb and both cutaways.
- Carry unanswered relationships into the track plan. If a local change leaves the larger experience
  wrong, fix that dependency first.

## 3. A case study of the inside

What makes this place unlike any other: floors, walls, ceilings, domes and vaults, columns, light (fire, lamps, none),
smell and sound, the builders' and the current owners' marks. Per room: floor, walls, ceiling, light, named props,
fitting props not named (marked inferred, with the reason), the one thing that must be seen. Write `inside.md`.

## Traps

- A building's side room drawn as its own house or miniature (the temple's Entrance Hall drawn as a hut): check every
  room of the place is in its space before drawing anything.
- Never invent rooms the map lacks; a missing piece is a model detail, not a room.
- Every floor of the place: the lower rooms (crypts, cellars, stairs down) get the same reading, pictures, materials
  and props as the halls above (the user, 2026-12-10: "There are like 5 rooms on the lower floor - do the same").
