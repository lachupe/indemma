---
id: "MAPEDIT.319"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
implementers: ["5bc737cf-c625-47d2-a772-5654c3b5afdc", "Mapedits"]
landed: "fb7375b9462f 2026-12-24"
landed_work: "bb2bcc57de04"
asked_user: "2026-12-24 fb7375b9462f 0642c14b47528423 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.319 — Door of 3166 Inside a Pond stands far from its water: read the room text, then lower the door or keep it under water

## Request

Request: 3166 is a door standing inside a pond (the bank census of 2026-11-03 gave it 53 R1 points). Read the room text FIRST: some MUME doors really are under water and lead to an air-bubble room, so a door below its water can be right. The bank check (water_verdict R1/R2) no longer counts door thresholds, so this is not a check debt; it is what is seen. 3166's text: "you dive under its surface... to the east a dark cavern", so likely under water on purpose.
Rooms / stable keys: 3166 Inside a Pond (terrain UNDERWATER), with its neighbours at the pond
Expected result: Decide from the text whether the door opens under the surface (then leave it, perhaps show the dive) or onto the shore (then move its floor to the shore).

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

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.
Outcome 2026-11-07 (batch e3-shire, branch mapedit/1107-e3-shire): no change, on purpose. The room texts say the door is under water: 3166 Inside a Pond (UNDERWATER) "You enter the pond and dive under its surface ... To the east, you see a dark, dangerous looking cavern"; east is 3167 Underwater Cavern (UNDERWATER, "The water is warmer in here ... a dead end ... leave before you run out of air"); 3166's up way leads to A Pond 3182 (the clearing), its down way to Bottom of a Pond 3157. The door is the cave mouth of space:underwater-cavern (front "3166 east", a cave portal at (176.5,-95)), drawn at the floor of the pond's water room, below the surface where the swimmer is. Moving it to the shore would contradict the text. The bank check no longer counts door thresholds (as the ticket says), so no check debt. Left: showing the dive (a way in drawn as a swim under the surface) is the openings/doors track; nothing to hand-edit. Undo: none (nothing written). Visual acceptance: pending.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Status 2026-12-23

Looked into today; it waits on FIX.1598 (a way in from an underwater room). Threshold room floor 8.92 = pond water level 8.92 (heights.json, water.json); bed 7.3; so the mouth stands ON the surface, not under it. Refutes the 11-07 note "drawn below the surface". Read in data; drawn mouth not seen. guard: none

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
