---
id: "MAPEDIT.66"
kind: "mapedit"
status: "open"
priority: "P3"
area: "geometry/presentation"
legacy_id: "MAPEDIT.66"
owner: "House kit"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/house-kit-all-1223"
worktree: "mume3d-fornost-walls-1223"
stage_note: "Reserved by House kit (agreed with Mapedits and Stabilize, 2026-12-24); work starts after the cities package has landed"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-fornost-walls-1223", "branch": "feat/house-kit-all-1223", "started": "2026-12-23T23:56:30Z"}
---

# MAPEDIT.66 — Angmar citadel: a complete rework as the Witch-king's seat, not a regular city; the skull over the gate at 102823

## Request

Request: the user, 2026-10-18, at Gates to the Citadel (102823) after MAPEDIT.47: "Oook, angmar needs a complete re-do some time later. This is not your regular city, this is a morgoths residence or something? We just deleted a prominent gate in the forest and the desc of this room 102823 states there is a skull above the gate. May be reuse that one at least."
Rooms / stable keys: the Angmar citadel (special:mume:12994237), Gates to the Citadel 102823; MAPEDIT.47 (roofs, the yard rock; closed) and MAPEDIT.48 (re-read the place) feed into it.
Expected result: the citadel laid out and drawn by its words as the dark lord's seat (not town houses); at least the gate at 102823 with the skull over it, reusing the prominent skull gate model taken off the orc outpost's wooden gate (111338).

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

**2026-10-24 audit:** notable-place model ticket (special model, generated door leaves later).

Triage 2026-11-07 (map-edit coordinator): another track's: models FEAT.178.

Capture rooms: 102823

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): fixed/closed by done ticket MAPEDIT.48

## Model plan (2026-12-11)

- Thing: none yet (Witch-king citadel of Angmar (a complete rework))
- Classification: needs the user's decision, no row written
- Place: the Angmar citadel (special:mume:12994237), Gates to the Citadel 102823 and the skull over the gate
- Culture: Angmar / the Witch-king (evil, Morgoth's servant)
- Tone: grim, black, cold, oppressive
- Existing models checked: building:dark-keep is requested (an evil place's keep), Entrance_Skull_Gate.glb is installed (the skull taken off the orc outpost's gate), building:dol-guldur-rockspire covers one place only
- Verdict: the question is in the QA ask list for the user; the ticket stays open and gets a row only after the answer.

## Map-edit package 2026-12-21

It waits for a model. 102823. Owner FEAT.178. No row is written, because the ticket's question to the user is open.

## Aligned with House kit 2026-12-24

House kit takes this (board b7f5e1fe8dc4); nobody else starts it.

## Last in House kit's list, 24 December 2026

The user: "I recalled another "city" - angband? the witch king city. It only appears "in a dream" in the game, when you do galadriels quest. But there is a whole zone. Add it to the veeeeery end of your list". The place is Carn Dum in Angmar (103008 names it; 102781 and 103006 only mention Angband). It is 98 connected rooms: about 15 of dark forest, the Iron Gates 102795, the Black Square 102796, the Dark Roads, the Gates to the Citadel 102823, the citadel with the Fountain Court 103000 and the Black Throne 103022. Order: after every other city, fort and village. The lids over its passages are FIX.1463, the bone fountain is in FEAT.246.
