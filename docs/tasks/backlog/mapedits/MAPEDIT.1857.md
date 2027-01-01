---
id: "MAPEDIT.1857"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The hut stands on the land by its road with its walls and roof, and its room inside has both"}
topic_plan: "self"
fast_check: "tests/test_whole_houses.py, tests/test_old_kit_list.py"
deep_check: "tests/old_kit_smoke.gd, tests/whole_house_smoke.gd and tests/entrance_models_smoke.gd on the next baked world"
---

# MAPEDIT.1857 — A Farmer's Hut (101801) has an inside of its own again

## Request

Request: <the user's words or a faithful short description>
Rooms / stable keys: <IDs and names; relevant adjacent rooms>
Expected result: <what should change in geometry/presentation>

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- <The requested change and how to see it, including nearby geometry that must remain correct.>

## Validation

Capture rooms: <room numbers for manual entries>
Use the reported camera for its room when available. Specify the relevant side and a view of the entire room.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Fact and owner: <the hand row this edit writes and the tool that owns it, e.g. room.hand_position: tools/place_by_hand.py>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: <before → after; reason/evidence>
Undo: <script/diff/journal and this ticket's touched entries>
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

## Note 2027-01-01

Cause: installing its whole house (FEAT.930) took the room's hand wall kit away. The layout then read it as a house and no longer as a cave, so its way in turned from an inside of its own into a small house standing in place. A whole house needs a frame of its own, so the game refuses it; no wall or roof is drawn and loose rocks ring the floor. Mend: a hand row for the place that says it is an instance, as 3079 has, then a found refresh and the layout, which wakes most of the bake. Red until then, for this room only: old_kit_smoke, whole_house_smoke, entrance_models_smoke, test_old_kit_list, test_whole_houses.

## Note 2027-01-01

Also red for this room until the mend: gate_unknown_beyond_smoke (101788 south | 101801 north, the leaf is 0.9 off its hinge's place).

## Note 2027-01-02

The user, 2027-01-02, asked whether to land over this room's red or repair it first: "Repair the hut". The repair is written: fix/farmer-hut-instance-0101 @ 509860e72b, one hand row (instance, front 101788 south), already part of integration/house-kit-next-0101. Open: the found refresh and the layout in the next bake, then the reds named here and a look at the room.
