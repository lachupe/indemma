---
id: "MAPEDIT.846"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Ok, keep it", "day": "2026-12-23", "source": "chat with the Mapedits session", "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44"}
closed: "2026-12-23"
---

# MAPEDIT.846 — 119318 east: Before a Crevasse, its level may belong to the same instance as the rest

## Request

Request: the user, 2026-11-16: "119318 - instance entrance, proper one i think. This whole level probably needs to be added to the same instance as the rest of the room, not sure."
Rooms / stable keys: 119318 (Before a Crevasse, space:a-space-in-the-ancient-broken-road-1), 119319 (Narrow Crevasse, space:glacier-ice-cave).
Expected result: Decide whether 119318's level joins the instance of the rooms round it; its way east stays a proper instance entrance (the standing rock model: an entrance inside another instance has no terrain).

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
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

## Batch 834 (map-edit coordinator, 2026-11-16)

Left open for the user's decision (not changed in this batch). The words: "119318 - instance entrance, proper one i think.
This whole level probably needs to be added to the same instance as the rest of the room, not sure." Today 119318 Before a
Crevasse is a room of the 13-room miniature space:a-space-in-the-ancient-broken-road-1 (arrows.json, space:map:119310), and the
Narrow Crevasse 119319 with 3 more (space:glacier-ice-cave) is an instance nested in it, entered at 119318 east: the proper
instance entrance the user names. Folding the ice cave into the miniature (a draft was made: reject glacier-ice-cave, lay
119319-22 as a column at (378,-141..-144), and add them to arrows.json's space:map:119310) would remove that entrance, against
the first half of the words; which "level" and "rest" are meant is not clear from them. Question for the user: keep the ice
cave as its own instance behind the proper entrance at 119318 east (no change), or fold the cave's 4 rooms into the miniature?

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/batch-834 gone (2026-12-01); back to the open pool.

## Status 2026-12-23

Waits on the user: keep the place as it is, or make the 13-room broken-road level an instance too.

## Question for the user

- Keep the place as it is, with the entrance you called proper, or make the 13-room broken road below an instance too? Recommended: keep it.

## Answer 2026-12-23

The user, 2026-12-23, on whether the ice cave behind the entrance at 119318 east stays its own instance: "3 Ok, keep it". No change to the map.

## Closed by the user, 2026-12-23

> Ok, keep it

Source: chat with the Mapedits session. Recorded by 920c6d17-8ad0-4929-8bcc-6df922eaad44.
