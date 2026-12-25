---
id: "FEAT.168"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.168 — A Portal look drawn on a rock or wall face: an instance's way in as an opening in a cliff, hill or monolith, not a free-standing model
## Goal and scope

The user, 2026-10-31, several times (MAPEDIT.194 at Blue Mountains 543: "the cave can become just a drawing on the southern wall, an entrance on a monolith wall"; MAPEDIT.225 at Old Outpost: "an instance entry, preferably of the 'drawing on the wall' type"; MAPEDIT.226 at Natural Chimney 113725: "an instance with 'drawing on the wall' type of entrance").

A Portal look where the instance's way in is an opening drawn in the face of the land beside the outside room (a cliff, a hill's side, a rock or monolith block): a dark doorway or cave mouth set into that face, no free-standing model in the open. Needs a face to draw on: the side's land must stand higher than the doorway (a hill, rock, cliff side kind).

## Acceptance

- A space's Portal can be given this look by hand (sportal ... look) and in a spec's portals.
- The opening sits in the face, flush, at the outside room's ground level, facing the room.
- Where no face stands behind the way, the look falls back to the cave mouth and says why.

## Validation

Not started; filed from the 2026-10-31 mapedit batch.

## Decisions and evidence

Related: PortalIcon.build_cave_mouth(), EntranceModels (cave_door), FEAT.96, FEAT.141 (exits and openings). Sources: MAPEDIT.194, 225, 226.

## Handoff / resume

Updated: 2026-10-31
Commit: none
Implemented: nothing yet
Validation: none
Next action: design
Blockers / unverified: none

## Refresh 2026-12-22

Its three sources are done: MAPEDIT.194, 225 and 226. ADR 0401 (a cave mouth gets a proper entrance) now decides the general case. Left: any way in at a cliff that ADR 0401 does not cover; if none is named, close.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
