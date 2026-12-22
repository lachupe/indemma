---
id: "MAPEDIT.7"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.7"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "413-424"
closed: "2026-10-15"
---

# MAPEDIT.7 Out of the Small Hut (7730) the body sinks into Base of a Cliff (7623) and the view goes through the ground

## Current triage

Arrival placement fixed map-wide, but presentation of hut/soil requires current acceptance; implementation is under FIX.79/R.3.

Evidence: ["TODO.md:413 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 413–424

- **MAPEDIT.7 Out of the Small Hut (7730) the body sinks into Base of a Cliff (7623) and the view goes through the ground**
  *the user, 2026-10-04, screenshot from under the hut*: "When going in and out of the 7730. After you walk out the
  small hut, you land in the souther room, but a bit closer to the northern edge. And in this case you "sink" a bit and
  start seeing through. No soil also?" 7730 (405,-57, exits south to 7623 and up, CLIMB, to 7731) stands over 7623's
  north edge; the hut is drawn floating with no soil under it, and the body's landing spot near 7623's north edge is
  below the drawn ground. Ticket: FIX.79.
  **Built on soil-hut (Map soil), unseen:** map-wide, not only the hut (the user: "happens all over across the map"):
  every arrival ended on the room's floor plane; Walker.player_spot() now stands on the room's own drawn ground
  (Walker.on_drawn_ground()). A survey of 574-652 rooms found 420-526 of 2870-3260 arrival spots more than 0.1 under or
  over the drawn ground before (field, forest, hills, mountains, roads, shallows; up to 2.8), 0 after
  (tests/walk_ground_smoke.gd --survey=N). The hut standing over the hillside with nothing under it is P3's (soil skirts).

## Handoff

### 2026-10-15 night-mapedits (batch night/mapedits: MAPEDIT.29, 23, 7, 18, 11, 6, 13, 19, 10)

State: needs-verification. Nothing left to edit: the arrival height is fixed map-wide (08808d7f, Walker.player_spot() on the drawn ground;
tests/walk_ground_smoke.gd holds 7730 -> 7623 and back within 0.1) and the hut's soil skirt landed (R.3 P3), per FIX.79.
walk_ground_smoke ran in this batch's gate (see the gate line in the batch handoff). Left for the user's eye only: walk
out of the Small Hut (7730, 405,-57) south into Base of a Cliff (7623) and back; the body should stand on the drawn
ground and the hut should stand on soil, not float. A view through the land from a low camera there is MAPEDIT.12's.
Undo: none (no entry changed). Found refresh: not needed for this record.

### 2026-10-15 eye-mapedits (batch eye-mapedits: MAPEDIT.4, 7, 12, 13, 16, 20, 21, 24, 25, 26, 28, 29; branch worktree-agent-afc6248a43e31adb1)

Off-screen pictures (xvfb, Forward+ on the RTX 3060 Ti, the user's overlay as committed, noon) in /home/aza/mume/captures-2026-10-15/eye/; the user's checklist is docs/visual-checks.md, section J, entry J-MAPEDIT.7.
Pictures: MAPEDIT.7-7623-play, -7623-low, -7623-hutwest-low, -7623-wide, -7623-eyes, -7730-eyes.
Reading: looks right. The body stands on the slope of Base of a Cliff (7623); first person from 7623 north meets the hut's wall at ground level with no view through the land; a rock-and-soil skirt carries the hut's west corner down to the stream, nothing floats. The Small Hut is drawn as a full-cell stone house (larger than "small"; not this ticket's question).
State: needs-verification. No edit; undo: none.

### 2026-10-15 the user's look (session mume-cf)

Accepted in the game: "7730 correct". The follow-up request (the hut as a miniature) is MAPEDIT.32. Status: done.
