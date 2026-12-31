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
- [Connect facts](#connect-facts-before-choosing-assets) as you read, before drawing the layout.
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

On the first reading, match each opening, landmark, change of level or missing wall to the words
on the other side. Follow clues to adjacent rooms without exits and distant viewpoints beyond the
walking sample. Read back from each target. Record what must be visible, what must stay hidden
and where the player can actually cross. A view alone gives no exit.

Use one [study row](../../../../docs/manual/looksmaxing.md#connect-the-evidence) per defining relationship.
Keep original units and distinguish quotes, inferences, latest user decisions and proposed dimensions.

| Evidence and decision | Consequence on screen | Current owner and gap | Proof |
|---|---|---|---|
| Room A words ↔ room B words, source and decision | What each sees, what blocks sight, way around or through | Drawing system, conflict, ticket or owner | Walk and reverse views, build, evidence and status |

Before committing to shapes, sketch a plan and vertical section on one height datum. Then compare
with existing geometry, model bounds and camera data. Check what fits before spending a bake.

- **Route.** Follow the whole walked line past terrain and barriers. Sum signed rises and drops over
  actual runs, allowing for level landings. Compare both sides of every threshold and close each
  loop at its starting height.
- **Space.** Place scaled, rotated model bounds on their real bases. Compare the highest tip with
  the lowest overhead across its footprint, including beams, ceilings and the start of darkness.
- **View.** Trace both sightlines past obstructions. Project the target into each actual camera frame
  using eye position, bearing, pitch, field of view and aspect ratio. Check which rooms and surfaces
  the runtime selects from each storey under its visibility rules, from miniature to full size.
  A clear line can still fall outside the frame or lead to a room the game never draws.

Carry forward earlier findings with their owners and proof views. Check each against current
decisions and link any superseding decision. Reopen affected rows after moves, resizing, shell
or visibility changes. Keep contradictions in the plan and resolve dependencies first. Use the
shared bake and planned views to update the same rows. Missing views stay unverified. This
reading needs no extra bake or capture.

**Gabil Felak.** The November 15 survey and November 24 study linked the opening about fifty
feet up the south wall of 63 with the missing north wall of 97311 and 97310. The walk goes via
the spiral from 18059 to 48. Keep apartments 97325–97328 behind rock. With the original report
camera in 63, the proposed raised sill at the old street edge (x −8, z 104, height +9.2 m)
projected to x = 1742 px, outside the 1280 px frame. Raising the street alone would fail.
The 20 m dark boundary also cut through a 31.65 m peak. The proposed 36 m boundary leaves
4.35 m above it. Check the reverse view into the cavern and the user’s gradual eastward
descent beyond the bend.

**Hillside.** Two homes dug into rising ground imply one landform, separate working entrances
and a believable view looking back downhill. Check the climb and both cutaways.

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
