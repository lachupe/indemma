---
id: "FEAT.230"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.230 — Model seats: the land shaped to a whole model's level pad (Weathertop's crown, towns, Rivendell)
## Goal and scope

The user, 2026-11-11, after the Amon Sul crown pictures: "It seems to me we need a kind of support for this model
embedding. Possibly also for cities and may be even rivendell? I.e. bake would setup certain borders in the landscape to
embed the model as a crown jewel. This is what i also planned to the miniatures."

A **seat**: a level pad of a stated size and height that a whole model stands on, the land shaped by the bake to meet its
edge. A model with a deep base (the crown's 2 m rock drum) has the land stop at the drum's foot; a flat one has the land eased
up to its rim over an apron. The body walks the pad (the room's plate), never the model; the model stays seen while the body
stands in it (unlike a miniature's shell, which comes off). One footing for every model on the land in the end (AGENTS.md
principle 1): Rivendell's `footing: "cut"`, Fornost's `"draped"` and the miniatures' terraces become seats.

Owned paths (expected): `src/shared/map/overlay_schema.gd` (space `footing` "seat", `seat_depth`, `seat_apron`, a model turn),
`bake/surface_io.py` (seats passed with the entrances), `bake/surface_plates.py` (the seat as the room's plate, a terrace like
`miniature_terraces()`), side pieces (seats skipped as town edges are), `src/runtime/world/model_footing.gd` (a SEATED footing),
`src/runtime/world/local_space_root.gd` (a group or one-room space whose model stays standing with the body inside),
`tools/found_gd/ground/ground_edges.gd` (`cuts_land()` under the drum only).

## Acceptance

- A space whose `footing` is "seat" gets a level plate the size of its model's bounds (times `model_scale`) at the height
  the heights solve gives its rooms; the land meets the pad's edge (drum foot or apron), no hole showing sky or soil.
- The model stands whole on the pad, its floor within 0.05 of the plate, and stays drawn while the body is inside.
- The ways of the rooms round it leave at the pad's rim; a model turn puts the model's openings on those ways.
- The bake's side pieces leave a seat's sides alone.
- Rules tests, not map state: a seated model's floor meets its plate; no side piece stands inside a seat's footprint.

## Validation

`tools/quick_gate.sh`; one `tools/preview_bake.sh` of the crown room with an off-screen capture; the release bake's heights
`unmet` checked for the step from the crown to the room south of it (4952, about 5 down).

## Decisions and evidence

- Design advice (Fable adviser, 2026-11-11, read-only, file:line verified unless noted): nothing existing fits a place one
  stands in. `footing` cut/draped are runtime only (the bake never sees a model: `bake/surface_io.py:178-193` passes only
  entrances; `ground_edges.gd:667-690`, `model_footing.gd:359-400`); `miniature_terraces()` (`bake/surface_plates.py:309`)
  flattens under a miniature, whose shell comes off inside (`local_space_root.gd:1120-1145`). Extend the plate: a room may
  own a plate (`built_floor`, `overlay_schema.gd:366-371`); ways already leave at the plate rim (`edge_point`).
  Unverified there: a group display with a model, and a model turn for spaces (only `model_shift` exists).
- The crown room 4951 already has a near-level plate: floor 17.17, rim radius about 5 all round, tilt (-0.05, -0.03)
  (`data/world/surface.json` plates, 2026-11-11); HS.121 raises it 9 over 4950. Its sides today are rocky steps and a ridge
  (side pieces) where the drum would stand.
- Coordinate with the hill shapes (P1.8): the summit's shape must respect a seat's flat top.
- Order: (1) Weathertop trial with existing means (the whole model as one hand prop line on 4951, FEAT.137 T2, done
  separately); (2) the seat footing, Weathertop then Fornost (M); (3) Rivendell, towns and miniatures moved onto seats (M-L,
  rivers and summits at risk; one bake worker at a time).
- The model: `building:amon-sul-crown-whole` (docs/model-requests.md; picture `things/building/amon-sul-crown-whole`).

## Handoff / resume

Updated: 2026-11-11
Commit: docs/amon-sul-crown-whole
Implemented: nothing; ticket only
Validation: none yet
Next action: after the Weathertop trial (step 1) is seen by the user, design the schema fields and the bake's seat plate
Blockers / unverified: the user's word to start; P1.8's hill rules

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
