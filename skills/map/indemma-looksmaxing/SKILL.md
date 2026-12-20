---
name: indemma-looksmaxing
disable-model-invocation: true
description: >-
  Give one place (a temple, a keep, a halls, a village) its full look, place by place: read every room in and around
  it, draw a new layout from the words and compare it with today's, study what makes the inside special, picture rooms
  with Codex to find props, then apply the layout, prompts, doors and new floors, ceilings, columns, murals and props.
  Use for "looksmaxing", "do the Blue Mountains treatment", "make this place look right", or a place-wide look pass.
---

# Looksmaxing a place

Runs: Opus in its own worktree, one place per run; the coordinator bakes and lands. The model of the work is the Blue
Mountains survey (indemma-knowledge `readings/blue-mountains-halls-2026-11-15`) and the east priest's temple
(`readings/east-priest-temple-2026-12-10`). The user, 2026-12-10: "summarize and improve everything i wrote down and call it
looksmaxing skill, we will likely apply it place per place".

Everything studied goes into one indemma-knowledge folder `readings/<place>-<date>/`; what the game reads goes on one
Indemma branch. One bake at the end (ADR 0140), never a trial per step.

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

## 3. A case study of the inside

What makes this place unlike any other: floors, walls, ceilings, domes and vaults, columns, light (fire, lamps, none),
smell and sound, the builders' and the current owners' marks. Per room: floor, walls, ceiling, light, named props,
fitting props not named (marked inferred, with the reason), the one thing that must be seen. Write `inside.md`.

## 4. Picture the rooms with Codex

Where we do not know what a room should hold, ask for a picture and read it.

- One prompt per key room from steps 1 and 3: the room's own words verbatim, its size, its light, the floor, walls
  and ceiling, and "an empty game room interior, eye level from the doorway, no people". Keep prompts in the folder.
- Generate with the local Codex CLI: `codex exec --skip-git-repo-check -s workspace-write "Generate one image from the
  exact prompt in ./ROOM.txt and save it as ./ROOM.png"`, run in an empty scratch folder. File each picture through
  `tools/images/img.py import FILE ID --provider codex --prompt-file ROOM.txt`.
- Read each picture: list what it adds that the words support (a prop, a material, a light), what it invents
  against the words (drop it), and what our catalogue already has for it (`docs/current/assets-and-models.md`,
  catalogues; reuse first). Write `pictures.md`: per room, keep, drop, have, need.

## 5. Apply

On the Indemma branch, in this order:
1. The layout fixes the user accepted (skill indemma-map-edits; `tools/place_by_hand.py`; sizes and moves, never by
   editing an `at` alone).
2. The place's model (skill indemma-create-models; a Codex picture from the reading's prompt, then Meshy
   `tools/meshy/meshy.py image3d`, finished by the class's `finish` line in `tools/meshy/family.json`).
3. Proper doors: every way in the text gives a door gets a leaf the model carries (`tools/blender/door_leaves.py`, then
   `tools/model_doors.py`); an open arch stays open; a way in the model draws itself is a portal with `"look": "none"`,
   never a second model.
4. Existing prompts and readings for the rooms (floors, ceilings, lights) where the place has none yet.
5. New pieces from the step 4 pictures: floors, ceilings, columns, murals, special props, each through
   indemma-request-model and placed with its quote (indemma-place-assets).
6. Every open ticket of the area from step 1, each with its `Fixes:` trailer; a drawing defect goes on a FIX and is fixed
   at its cause, a place wish as a hand edit.
7. Store push for new models (`tools/store.sh push --only props`), commit `data/store.json`, gate, hand over with
   PLEASE LAND. Pictures of the result come from the coordinator's bake.

## 6. Show it in the game

The pictures and the reading are worth keeping and showing (the user, 2026-12-10: "embed some images in the game,
similar to the zone images. Add special places images and texts"). Keep every picture and study in the knowledge
folder (`pictures/`, with its prompt beside it). A place's picture and a few lines of its text can go into the game the
way zone pictures do; until that exists it is a ticket, not part of the run.

## Traps

- A building's side room drawn as its own house or miniature (the temple's Entrance Hall drawn as a hut): check every
  room of the place is in its space before drawing anything.
- The model's +Z faces the front way; turn the mesh before cutting doors.
- Codex fills old stone with Gondor's White Tree, ivy and blood. Name the place's own ornament in every prompt and
  forbid the rest; read each picture for drops before taking anything from it.
- Never invent rooms the map lacks; a missing piece is a model detail, not a room.
- Every floor of the place: the lower rooms (crypts, cellars, stairs down) get the same reading, pictures, materials
  and props as the halls above (the user, 2026-12-10: "There are like 5 rooms on the lower floor - do the same").
- Codex refuses some prompts with "Invalid prompt: your prompt was flagged as potentially violating our usage policy"
  and, with its output hidden, that looks like a hang until the timeout. Keep its output in a log and grep `^ERROR` after
  each call; on a refusal rewrite the prompt plainly (a tower window "looking far below" was refused; "distant hills
  through the arch" was not) instead of retrying the same words.
- Any prop may stand anywhere (ADR 0318): a hand row may use a piece the word rules also place; give it a gem block
  `[width, depth]` from the installed model when a row first uses it.
- A place on a hill: its footprint stands on the floor of the room whose hill it shares, named by a non-front Portal
  with `"stands": "room"`, not on its front room's slope (the east priest's temple on Among the Ruins 5705).
- Before a store push after merging main: pull, restore only your own files from the kept set, and check
  `git log` of the store's pack that nobody else pushed in between; a stale checkout can overwrite other pictures.
