---
id: "MAPEDIT.1861"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "bugs-towns"
verification: {"scenario": "The low hall's slab covers the whole hall, whatever room stands over it", "visual": "No part of the pool lies open from outside"}
topic_plan: "self"
fast_check: "tests/test_fornost_baths.py"
deep_check: "tests/fornost_crowns_smoke.gd"
requests: ["MAPEDIT.1843"]
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "Claude Opus 5.6", "day": "2027-01-02", "sha": "fc4b1e879921", "verdict": "land", "check": ["test_fornost_baths.py"], "remaining": "picture of 3855 after the bake", "source": "review report of the tip to bugs-towns, 2027-01-02", "topic": {}, "recorded_by": "unregistered"}
implementers: ["bugs-towns", "local_bugs-towns-0102"]
stage: "handed-over"
branch: "mapedit/towns-bake-0102@fc4b1e8799"
worktree: "mume3d-bugs-towns-0102"
stage_note: "Reviewed LAND. Needs the bake. tower_bodies and roof_walk smokes pass on this tip."
assignment: {"session": "local_bugs-towns-0102", "name": "bugs-towns", "machine": "archalpha", "worktree": "mume3d-bugs-towns-0102", "branch": "mapedit/towns-bake-0102@fc4b1e8799", "started": "2027-01-02T16:45:02Z"}
---

# MAPEDIT.1861 — Fornost bath 3915: the roof covers only the west half of the pool

## Request

Request: the roof of the Fornost bath hall covers only the west half of the pool (left over from MAPEDIT.1843).
Rooms / stable keys: 3915 (the pool), 3914 (the bath house in front of it), 102590 (the bedchamber over the east half).
Expected result: from outside, one low flat roof covers the whole pool hall, under the floor of the bedchamber.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- From the street and from above, no part of the pool of 3915 lies open.
- The low roof stays under the floor of 102590, so nothing shows inside that room.
- A rim stands only on the side where no roofed room joins the hall.

## Validation

Capture rooms: 3915 3919
Use the reported camera for its room when available. Specify the relevant side and a view of the entire room.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Fact and owner: the Fornost crowns in data/house_kit/fornost_crowns.json, written by tools/house_lab/city_crowns.py
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: the low hall's slab goes from half the hall to the whole hall; no hand layer row changes.
Undo: revert the commit and run tools/house_lab/city_crowns.py again.
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: <IDs or none>

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: <expected result met, outstanding issue or not checked>
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: <not needed, pending or completed; designated writer/shared evidence>
Visual acceptance: <not inspected, requested off-screen or user accepted; named view>
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: <per-ticket result>

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

## Found 2027-01-02

Seen from outside in the 3919, 119803, 3923 and 3856 overviews; from inside there is a plank ceiling. Left over from MAPEDIT.1843 (closed on the user's word). Needs a bake. Pictures: storage/topics/mapedit-handover-0102/pictures/req2.

## Cause 2027-01-02

tools/house_lab/city_crowns.py cut the low hall's roof where the upstairs bedchamber 102590 stands, as if that room covered the rest. From the street, rooms on storeys above the shown one are not drawn, so the east half lay open. The roof now spans the whole hall, 5 cm under the floor of the room above.

## Independent review 2027-01-02 · 643d1fd9ab · indemma-reviewer agent (towns)

- reviewer: indemma-reviewer agent (towns)
- model: claude-opus-5-6
- day: 2027-01-02
- sha: 643d1fd9ab
- verdict: land
- check: test_fornost_baths.py
- source: storage/topics/bugfix-0102/towns/review.md
- recorded_by: unregistered

## Independent review 2027-01-02 · fc4b1e879921 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: Claude Opus 5.6
- day: 2027-01-02
- sha: fc4b1e879921
- verdict: land
- check: test_fornost_baths.py
- remaining: picture of 3855 after the bake
- source: review report of the tip to bugs-towns, 2027-01-02
- recorded_by: unregistered
