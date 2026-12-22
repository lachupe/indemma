---
id: "MAPEDIT.1364"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
stage: "in-progress"
branch: "mapedit/1221-pkg-1221"
worktree: "mume3d-me1221pkg"
stage_note: "Map-edit package 2026-12-21: edit written and reviewed, applied after 0.3.0, rides in the next shared bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221", "started": "2026-12-21T21:59:23Z"}
---

# MAPEDIT.1364 — 4602 In Front of a Big Cliff: no cliff; the road above is lower; the hidden north door drawn as a thicket

## Request

Request: <the user's words or a faithful short description>
Rooms / stable keys: <IDs and names; relevant adjacent rooms>
Expected result: <what should change in geometry/presentation>

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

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
Area: heights and sides (reading facts, the solve, the side of a hidden door)
Depends on: none
Owner: unassigned
Branch / worktree: records/exits-1205 (this record only)

## Goal and scope

The user, 2026-12-05 (verbatim): "Yes, 4602 it was. Stupid room, but actually specifies that you stand in front of a cliff!" and "And our map has no cliff :(".
4602 In Front of a Big Cliff (FIELD, the one-way cliff zone south of the Old East Road, west of the Bridge over the Nen-i-Sul): "In front of you stands an impressive cliff. It seems impossible to climb on it. You search for an exit but you must give up and return by the same way". North: a HIDDEN DOOR to 3431 Old East Road, two cells north, no exit back (a true one-way, right in the map).

What the bake does today (2026-12-05, main):
- read: readings_land form cliff_foot 0.9 ("In front of you stands an impressive cliff"); features.json a cliff, h 9.6, side "here" (no direction);
- lost: no step turns a cliff foot with no direction into a rise toward the way it faces (the hidden north door);
- overruled: reading_facts rr:mume:14807536>mume:9055480 rise 0.0 (context "the level of every way", soft, held): floors 4602 = 4.81, 3431 = 4.10: the road above the cliff stands lower than the room at its foot;
- the north side is a door (opening, thicket leaf on both faces), so no closed cliff face is laid either.

Wanted: the road (3431) on top of the cliff, about the cliff's height above 4602; 4602's north side a cliff face with the hidden door set into the rock (a crack or hidden way in the cliff), not a thicket. Fix at the source where it is a rule: a cliff foot's cliff stands toward its one way out that leads up (or, where the words give no direction, toward the hidden/one-way exit); the context "every way is level" yields to a stated cliff.

## Acceptance

- 3431 stands about the cliff's height above 4602; a cliff face on 4602's north; the hidden door in the rock.
- The rule (if one is made) is tested on made rooms, not this room.

## Validation

A bake's heights.json and edges for 4602/3431; a picture of the room from the south.

## Decisions and evidence

- Found while checking the user's one-way door memory (FIX.928's notes). The connection is right; only the land and the look are wrong.

## Handoff / resume

Updated: 2026-12-05 (local time)
Commit: text only (this record)
Implemented: nothing
Validation: none
Next action: decide hand statement vs rule (a cliff foot facing its hidden one-way way out); then the side's look
Blockers / unverified: none

## The rock door is its own ticket

2026-12-22, Bake session: the cliff rides in the 13:00 bake without the rock door (row door_looks taken out, 1bc7c073af), because the rock door took the wall beside the way. The rock door is FIX.1522.

## The door in the cliff, 2026-12-22

The user asked for the cliff ("And our map has no cliff :("). It is in the 13:00 bake of 2026-12-22: 3431 stands 6.0 over 4602. That the hidden way north is a door in the rock was our own reading, not the user's words. Its row door_looks north=rockdoor on 4602 is taken out again (1bc7c073af), because step 7s stopped on it (T8, seat unlaid). Bake's explanation: the leaf stays a thicket, because the door's word "bushes" is read before the hand's look; the door's front was taken as 3431, the cliff's top, not 4602 at its foot; and no rock face is seated in the land for a way between two outdoor rooms. That needs code and is FIX.1522. So this ticket does NOT stay open for the door: it waits only for the landing and for pictures that show the cliff from 4602.
