---
id: "FIX.872"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "8efc4f3134e3 2026-12-04"
stage: "shots"
stage_note: "landed 2026-12-04; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.872 — portal_icons_smoke red on main: new_hobbit_hole's smial ground and four Shire hobbit holes with a house entrance model (after the folk sizes)

## Shots proof handoff 2026-12-07

Proof route: `portal_icons_smoke` green on landed main, covering both the new_hobbit_hole fit and the entrance-model rule. The shots session names this in `prove_by` in commit `381d5580d`; the coordinator should retain that field when integrating these notes.

For visual verification, prepare each world-map front from outside at eye height in daylight (hour 12.5):

- space:house-3079 (Old Captain's Home).
- space:fishing-supplies-store.
- space:maggot-s-farm.
- space:mayor-of-newbury-s-office.

The shots session judges whether the entrance is the hobbit hole or house the rule says. Interior pictures of room 3079 do not show its world front. The user's existing new_hobbit_hole decision (keep it and seat it lower) remains the reference for that model; this list changes no design or verification verdict.

## Goal and scope

tests/portal_icons_smoke.gd (map tier) is red on main (found 2026-12-04 by the Blue Mountains session at main f07576c37, run alone in a
set-up worktree of main's code; the same two checks red on fix/drawn-models-851, so no branch's):
- "The new_hobbit_hole fits a smial's ground on a cell: [P: (-8.0, -8.0), S: (16.0, 16.0)]"
- "Every Meshy entrance on the map is where its look belongs": space:fishing-supplies-store, space:house-3079, space:maggot-s-farm,
  space:mayor-of-newbury-s-office: "a model for a house house (hobbit-hole true)".
The last main commits touching what it reads are the folk sizes (ADR 0215 slice 1): 6c4eb9c38 "SmialModel: read FolkSize directly",
636422cbc "WIP folk sizes ... cave_shell and SmialModel read it". Find which rule moved, fix it at its owner (never re-record the check).

Fact and owner: <tools/facts.py who SmialModel / FolkSize>

## Acceptance

- portal_icons_smoke green on main with no check loosened.
- The four Shire places draw a hobbit hole (or the house the rule says), and the check says why.

## Validation

portal_icons_smoke alone (`-- --map=...`); quick_gate.

## Decisions and evidence

Logs: <storage>/jobs/main-portal-icons2.log (main's code), <storage>/houses-sides-1202/fix851/portal_icons_smoke.log (FIX.851's branch).
Filed at the Coordinator's word, 2026-12-04.

## Handoff / resume

Updated: 2026-12-04 (CET)
Commit: none
Implemented: nothing
Validation: red on main as above
Next action: diff SmialModel's ground/fit and the entrance look rule before and after 636422cbc
Blockers / unverified: whether the folk sizes are the cause (the likeliest, not proven)

Slice 2026-12-04 (wide2/blue-mountains), the entrances: four Shire hobbit holes took a house's Meshy entrance from the bake (mouth_seats
`entrances`) because the bake's own veto, bake/entrance_fronts.py homes(), knew only places NAMED a hobbit hole or smial, not the Shire's
unnamed holes the game draws as holes (Settlements.is_smial() by the region). One owner now: Settlements.hobbit_house() (is_smial() or
is_home(), the latter moved from the rooms layer's Smial), asked by PortalIcon and by the edge bake (the portal's `hobbit_house` fact ->
DoorLook.entrance_model_of() gives no look); homes() deleted. Facts row place.hobbit_house (forbids Smial.is_home( and a Python read of
smial.HOME_WORDS). Bake code: the edges stage. portal_icons_smoke's entrance check waits for that bake (it reads the shipped seats).
Not fixed, a design call: "The new_hobbit_hole fits a smial's ground on a cell" fails since the folk sizes (ADR 0215): house_scale() caps
it at one storey and a hobbit's door at most 2.3 (its door 1.9: at most 1.21), so it stands about 8.4 across, under FILL_LEAST 0.55 of the
16-unit ground (8.8). It has never been drawable since (fit() refuses it; MapRoof tries the next model). Options: (a) the pool holds only
models that can fill a cell at their folk's size (dropping it shifts every Shire hole's hash pick: visible), (b) a smaller FILL_LEAST for
the holes, (c) drop the model from the pool data. For Fable or the user.

Decided by the user, 2026-12-04 (relayed by the Coordinator), of new_hobbit_hole after seeing it (not a remesh: its shape and its own
reference image say a FEAT.271 generation of 11-23): "Keep, seat it lower (Recommended)". It stays in the pool; data/props/hobbit_holes.json
gives it its own least share of the cell, `fill_least` 0.4 (SmialModel.fit()), so at a hobbit's door (8.7 x 6.7) it stands at the cell's
front sunk into its hill, the turf behind it. portal_icons_smoke's "fits a smial's ground on a cell" holds it.

## Capture (2026-12-04, verify backlog)

Rooms from this record's own evidence, for tools/verify_tickets.py capture.

Capture rooms: 3079 (Old Captain's Home, a Shire hobbit hole: no house entrance model)

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the place the words name. All four 3079 pictures are night shots from inside the house instance (a walled stone-floored room alone in the dark). None shows the world-map front of space:house-3079, where the entrance model (house versus hobbit hole) stands. The ask is also a test (portal_icons_smoke) and covers three other places.
Missing view: The world front of space:house-3079 from outside at eye height, daylight (hour 12.5), showing its entrance model; same for fishing-supplies-store, maggot-s-farm and mayor-of-newbury-s-office. Or prove with tests/portal_icons_smoke.gd green on main
