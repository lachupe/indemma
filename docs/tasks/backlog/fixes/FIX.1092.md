---
id: "FIX.1092"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "8b82c1d93467 2026-12-12"
stage: "fixing"
branch: "main"
stage_note: "Laptop stabilization session, 2026-12-19"
assignment: {"session": "60a59fa4-9e14-4e7b-9232-08bcdf18b42f", "machine": "dmitrijs-barbarins-thinkpad-t14", "started": "2026-12-19T07:40:06Z"}
---

# FIX.1092 — The hatch lid over a catacomb way down lies flat at its middle's land height and stands over the land downhill (10972)
## Goal and scope

catacomb_entrance_smoke: `10972: the lid of the way down on the land (0.19 over it)`: the hatch over the catacomb way down (RoomExits.build_vertical_door(), Hatch_down) is laid by Placement.lay_point() at the land under its middle; on 10972's slope its downhill foot stands 0.19 over the land (foot -1.04, land -1.23). Not FIX.1091's cause: unchanged by that fix.

Fact and owner: way.lid (owner WayShape.hatch() for its place; its footing on the land RoomExits.lay_lid() -> Placement.lay_on_land()).

## Acceptance

- A way's lid lies on the land under its whole footprint (its lowest edge within LANDED_TOLERANCE), never only at its middle.

## Validation

catacomb_entrance_smoke by name.

## Decisions and evidence

- Seen 2026-12-11 on 470966baa1 and the relshape branch (<storage>/jobs/rs-cata.log). Was green on 2026-12-08 (the c6-main run in storage), so a later land or footing change tilted the ground under it; not traced.
- Cause (2026-12-11): 40b442b0fe (12-10, MAPEDIT.1181/FIX.1061) sizes a way down's lid by WayMouth.cover() (the opening and the
  natural ring) and RoomExits.lid_size(); the wider lid was still laid flat by Placement.lay_point() at the land under its middle.
  12-08: lowest piece foot -0.97 over land -0.94; after: -1.04 over -1.23 (its downhill rail further out on the slope).
- Fix: the lid is laid after its pieces are built, by its whole footprint (RoomExits.lay_lid(): the union of its meshes):
  Placement.lay_on_land() leans it to the land (at most Placement.MAX_LEAN, about the footprint's middle) and lowers it till no
  point of its rim stands over the land. lay_point() deleted (its one caller).

## Handoff / resume

Updated: 2026-12-11 Europe/Riga
Commit: branch fix/release-map-shape-2
Implemented: RoomExits.lay_lid(), Placement.lay_on_land(); lay_point() deleted; facts.json way.lid notes it.
Validation: catacomb_entrance_smoke alone: PASS (10972 foot -1.69, land -1.22).
Next action: none.
Blockers / unverified: on very steep land (13612) the lean is capped, so the uphill edge goes deeper into the land than before.

## Acceptance 2026-12-16: broken

The user's words (tools/accept.py, 2026-12-16-1745.json):

> The foliage is not lying where the entrance is. It is at the edge of the model covering the exit down
