---
id: "MAPEDIT.84"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.84"
owner: "unassigned"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.84 — Great Gates (16350, 17903): the south face looks box-like and straight

## Request

Request: Follow-up the user approved on 2026-10-21, after the Gates work (bake ed9eac7a, heights_hand.json HS.38 set_in, Great Gates built floor). The user's standard: the Gates "were perfect before we started all the changes, they should stay about the same or better". Since the height-field bake the Gates' south face looks box-like and straight.
Rooms / stable keys: 16350 (the gate, front and stair views) and 17903 (the eyes and the north/south sides); the comparison captures are in ~/mume/storage/captures/great-gates-2026-10-21/ (sheet-*.png, sheet2-*.png: before / now / after / after2).
Expected result: The south face reads as rock that wanders, not a straight box edge (no straight lines in nature), while the gate itself, the built floor and the stair keep the before look.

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

**2026-10-24 audit:** recheck after FIX.268 lands (cliff faces off cell lines), then FEAT.91 package 10.

Triage 2026-11-07 (map-edit coordinator): another track's: FIX.268 (done)/FEAT.91.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 16350:south draws 17 ice/rock/stone pieces, 17903:south 20; pieces climb 60.3-66. Taste, data cannot decide. guard: none Owed: a picture after the next bake (Recommend: show one before/now picture of the south face and accept it if it reads as wandering rock. Capture MAPEDIT_84:16350:side:south).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
