---
id: "FEAT.221"
kind: "feature"
status: "done"
priority: "P2"
area: "architecture/bake"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.221 — Props and terrain decided from room words at runtime move into the bake (the bake decides once)
## Goal and scope

The user's principle (FEAT.216, 2026-11-09): "the bake decides once; after-bake logic may move, hide, reshape or open what the
bake laid, but never decides again from the room words." FEAT.217 moves door looks into the bake. Outside doors, runtime code
still reads a room's description to decide what stands there. Found by FEAT.217's forbid-check (feat/217-client), lines that read
`"description"` in src/runtime:

- src/runtime/rooms/prop_wall_art.gd (2), prop_looks.gd (1), map_props.gd (1), nature_kit.gd (1): props and their looks;
- src/runtime/rooms/map_terrain.gd (1), room_borders.gd (1): terrain and borders;
- src/runtime/world/local_space_root.gd (3): local spaces.

Each read either picks something the bake should decide (move it into the bake's records, FEAT.126's props layer or the edge
bake) or only labels or moves what the bake laid (allowed; say so in the code). The props layer (data/overlays/props.json,
FEAT.126 stage 2) already exists and is "not loaded by the client yet" (stage 3): this record is that stage's word-free rule.

## Acceptance

- No runtime code decides a prop's, terrain's or border's kind, look or place from a room's words; what it shows comes from
  the bake's records. A forbid-check over src/runtime (the same style as tests/test_no_client_door_look.py), ratchet to 0.
- Labels, hover text and the dossier may still show words.

## Validation

The props and terrain smokes; a props bake; the census of props before/after.

## Decisions and evidence

- Split from FEAT.217 by the coordinator, 2026-11-09: FEAT.217's forbid-check counts "description" only in door code.
- After the mains; with FEAT.126 stage 3.

## Handoff / resume

Updated: 2026-11-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after the mains: a study of each read above (decides vs labels), then the move
Blockers / unverified: FEAT.217 lands first

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
