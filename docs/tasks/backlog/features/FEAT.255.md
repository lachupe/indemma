---
id: "FEAT.255"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.255 — Landmark models over a group of rooms: one model draws several rooms, walked on and under (the Great Causeway first)
## Goal and scope

The user, 2026-11-12, on the Great Causeway: "would it be possible to create ONE model for the whole causeway and place it for 3 or
4 rooms? where the user can walk ON it and BELOW it? And the model completely overtakes drawing of the upper rooms?", then "I guess
this kind of 'model for the whole room' might be a trending thing, we will use it for many important places".

A **landmark model**: one model drawn for a named group of rooms (a space or a hand list), standing over all of them, with the group's
own drawing (decks, sides, props the model replaces) left out. The body still walks the rooms' baked plates, never the model: the bake
sets the group's room heights to the model's walking surfaces (a deck, a floor), and rooms under it (a level below) keep their own
ground among its columns. This is FEAT.230's model seat widened from one room (Weathertop's crown) to a group; build it as one footing,
not a second system (AGENTS.md principle 1). Expected paths: as FEAT.230 (overlay_schema space fields, bake/surface_plates.py, the side
pieces skipping the group, model_footing.gd, local_space_root.gd), plus the bridge layer (ObjectBridges: a group's rooms draw no deck).

First use: the Great Causeway (FEAT.120): 12132 (south arm), 12133 (corner, south to west), 12138 Ruined Bridge on the Causeway,
12139 (west end); under it 95760, 99350, 95762 Under the Causeway at marsh level. Picture prompt 31 (`building:dwarven-causeway-whole`,
an L of 32 m + 48 m, columns every 16 m, the ruined middle span; 15,000-20,000 triangles, about 5,000 a room, 15 credits) is in
docs/image-batches/2026-11-12-kits-study2.md, not generated. Later candidates: town centres, Rivendell's house, Fornost's hill, great
gates, the Last Bridge, Orthanc's ring.

## Acceptance

- A group with a landmark model draws the model once, placed and turned from the group's frame; its rooms draw nothing the model
  replaces (decks, side pieces, listed props).
- The group's walk surfaces meet the model's within 0.1 (rules test: a model's walk surface over each of its rooms meets the room's plate).
- Rooms under the model (a lower level) stay walkable among its columns; no column stands on a way between them (rules test).
- Moving a room of the group (a map edit) shows: the group check reports the room off the model's footprint (a warning, not a guess).

## Validation

`tools/quick_gate.sh`; one `tools/preview_bake.sh` of the causeway rooms with an off-screen capture from above and from under it.

## Decisions and evidence

- 2026-11-12, culture-kits session: chosen for now, the per-room kit pieces (prompts 29 dwarven-causeway-span and 30 -corner, 30 credits),
  drawn by the bridge code instead of build_viaduct()'s boxes; this ticket is the whole-model way after FEAT.230's seat exists.
- Trade-offs told the user: one designed piece (no seams, a real ruined span) against a fixed layout (a map edit that moves a room
  breaks the fit and the model is made again) and new code (group seat, heights from the model).
- Lore (2026-11-12): MUME's texts make the causeway dwarven ("Built by the dwarves five thousand years ago", 12133).

## Handoff / resume

Updated: 2026-11-12
Commit: feat/kit-models-batch1
Implemented: nothing; ticket and picture prompt only
Validation: none
Next action: after FEAT.230's single-room seat, design the group seat with the causeway as its proof
Blockers / unverified: FEAT.230 first; the user's word before generating prompt 31

## Dependency taken from this record's own text, needs the single-room seat first (2026-12-25)

Depends on: FEAT.230

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
