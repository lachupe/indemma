---
id: "FEAT.562"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.562 — 3D layout editor for the map overlay: layers, select and move rooms on the grid, drafts, mapedits highlighted, store a change for the bake
## Goal and scope

The user, 2026-12-08 (exact words): "Crazy and late idea. Why dont we have an easy layout editor, in 3d? For complicated
places, something similar to the layout picker? Wishes - layers, possibility to switch between layers, while still
seeing the one above a veeeery bit. Can select rooms in 3d, move this rooms around, sticky to grid, The drawing may be as
you did zmud style or pandora style - squares with line between them. I want to be able to tell you to open some zone or
instance or map area. I want to highlight mapedits here I want to be able to prepare some layout change and store it,
for bake I want to be able to store drafts and be able to return to them. This is for now just about the overlay on top
of mmapper, just coordinates."

Scope: room positions only (the layout overlay over MMapper's grid): no geometry, no props, no land.
- Draw: rooms as squares with lines for exits (zMUD / Pandora style), in 3D; one layer per storey; the active layer full,
  the one above (and below) faintly visible; switch layers.
- Edit: select rooms (one, a box, a connected run), move them, snap to the grid; ways that break (rooms no longer
  touching, overlaps) shown at once.
- Open by name: a zone, an instance (space id) or a map area (box), on the user's word ("open the Troll Caves").
- Mapedits: rooms that MAPEDIT tickets name, and hand lines already in layout_hand, highlighted with their ticket.
- Drafts: save, list, reopen; a finished draft becomes a place_by_hand file (each line with evidence and the user's
  words), which the bake reads like every hand layout.
- Prior art (the user: "emyn layout picker it was"): the Emyn study's canyon fitter (indemma-knowledge proposals/emyn-heart-2026-11-22/emyn-canyon-fitter.html).

## Acceptance

- Open the Troll Caves and the Emyn heart by name; three storeys, the one above faint.
- Move a block of rooms, save a draft, reopen it; export it as a place_by_hand file the bake accepts (layout check:
  no two rooms on one cell and storey, exits still touch or are listed as lines).
- Rooms named by open MAPEDIT tickets show highlighted with their ids.

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## The user, 2026-12-08, on the frame (exact words)

"This editor should be mmapper grid editor, or rather overlay on top of mmaper editor. The coordinate should not go
crazy. Maz be squeezing should be supported, no miniatures. They are kind of instances"

Read as: positions are MMapper's integer grid plus the overlay's hand positions on that same grid (no free floats);
squeezing = a room drawn smaller than a cell so several fit where the grid is crowded (sizes and snaps of 1/2 and 1/4
cell, the hand layer's size.cells 0.25-1); miniatures are not a separate mode: they are opened and edited as instances.

Correction, the user, 2026-12-08: "Sorry, my bad. It shows rooms as mmapper + our existing layout overlay lay them"
So the editor shows the rooms where the game's layout puts them (MMapper's grid with the overlay applied: hand
positions, spaces and their frames, sizes), read from the game's own resolved layout (tools/space_dump.gd --all, one owner
of the layout), and writes its changes as overlay lines in the frame of what is edited (the world grid, or an
instance's own grid), snapped to that grid or its halves and quarters.

## Plan (the user, 2026-12-08: "Can you split the editor into smaller tasks and let local codex agent implement them? Can you run it and control the execution?")

One branch feat/layout-editor-562; each slice a `codex exec` run in this worktree (sandbox workspace-write), briefed,
reviewed and tested by the arch Release train session before the next; one gated hand-over at the end.
- S1 tools/layout_editor/export.py: open a zone, instance or box; rooms, exits, storeys and frames from the game's own
  layout dump (tools/space_dump.gd --all, made by the session), hand lines and MAPEDIT rooms marked.
- S2 tools/layout_editor/server.py (standard library): page, open, drafts list/save/load, check, export.
- S3 the page: three.js (vendored with its licence), squares and exit lines, one layer per storey, the one above and
  below faint, top and 3D view.
- S4 editing: click, box and connected-run selection; drag snapped to 1, 1/2, 1/4 of the edited frame's grid; overlaps
  and broken exits red.
- S5 drafts and mapedit highlights in the page.
- S6 export to a tools/place_by_hand/ file; the check re-runs the layout dump with the draft (the session runs it).

## S7 (the user, 2026-12-08, after a look: "looks nice. can i open big world?" and "gotta add entrances. and may be room descs in tool tip or additional view")

- `world` as an Open name: the whole world grid (about 21,000 rooms).
- Entrances: every instance's portals (space_dump --all `portals`: key, look, at, size, facing, storey) and front room
  marked in the world and area views with the instance's name; a click opens the instance; inside an instance, its
  front room and the side it attaches on.
- Room descriptions on demand: an excerpt in the hover tooltip and a side panel on click (description, terrain, area,
  exits, MAPEDIT ids).

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
