---
id: "FIX.96"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.96"
owner: "Caves track session"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1450-1456"
---

# FIX.96 A dark vertical line down the cliff and a long spike out of the slope on the Grey Mountains climb

## Current triage

Grey Mountains cliff spike/line remains a lead; existing overlap/faces diagnosis not established.

Evidence: ["TODO.md:1450 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1450–1456

- **FIX.96 A dark vertical line down the cliff and a long spike out of the slope on the Grey Mountains climb**
  (F S · U M · I S · C M) *the off-screen pictures of 2026-10-08 (05-grey-climb-c at 7648, -d at 7647); looked at,
  not found*. In -c a thin dark line runs straight down the cliff east of the body (about 6 east of the room's
  middle, from the floor to the picture's edge); in -d a long thin dark sliver points out of the slope east of 7647.
  7648's south side is built in two pieces (`Ground/Side3/Piece0` and `Piece1`, their `Face/Rock` 14.2 and 13.2
  tall, overlapping from 0 to 1.15 east) and its ground's skirt reaches 10.4 under the floor; 7647's south face is
  19.4 tall. Lead: the end of 7648's face at its east edge, or the seam of the two pieces, seen edge on.

## Handoff / resume

### 2026-10-15, night run (night-ground, branch `night/ground`): looked at, not changed

The record's geometry is gone: on today's main (probe `storage/night-2026-10-15/ground/probe_faces.gd
--rooms=7648,7647,7649`) Climbing into the Grey Mountains 7648 (floor 85.5, relief 0.8) has 7647 west of it (89.0) and
7649 east (82.0); its south side faces nobody and carries only a lip (`FaceLip`, 3 tall), no 14-unit faces. What
remains of the kind: each side of these mild miniatures is built in two pieces (relief 0.8), and the two pieces of
7647's east face down to 7648 do not agree at their seam (z = 0): Piece0's rock tops at -0.01, Piece1's at +2.21
over 7647's floor, and the dressing stones of the two pieces step by about 3 there. A crest that jumps 2.2 at a
piece seam is a vertical edge seen edge on, the record's "dark vertical line", but that this is what the 2026-10-08
pictures showed is not established. Code: the pieces are `MapRoomView.ground_side()` holders (Piece%d) filled by
`build_face()`; the cliff look is `GroundEdges.cliff_side()` (tools/found_gd/ground/ground_edges.gd, mume-da's area tonight).
Next: a capture of 7647 looking east (the user's to ask for), then make the two pieces read one crest along the side
(as the window's own long sides do). Kept open.

## Note 2026-11-17 (ticket housekeeping)

Legacy import; needs one look at a picture of the place before closing; pictures are not allowed at present. Status unchanged.

## Closed (2026-12-17)

Superseded; the drawer the record's lead names no longer draws these sides.
- The 2026-10-08 geometry was already gone on 2026-10-15 (7648's south side a 3-unit lip, no 14-unit faces). The one
  lead left was the client's per-room ground side built in two pieces (RoomGroundFrame.ground_side() "Piece%d", filled by
  RoomFaces.build_face()) whose crests disagreed at their seam.
- Today RoomFaces.build_face() returns at once for a surfaced room (`if view.surfaced: return`, surfaced() a baked ground
  record, GroundHeight.surfaced(), since "Rip out, cut 3" f74717729f): an outdoor room on the world's land, as the Grey
  Mountains climb (7646-7649) is, draws no faces of its own. Its falls are the land's: the planes stage's natural faces on
  one wandering line (FIX.268, bake/face_line.py; the bake's --verify fails a natural face between rooms on a cell's line).
- What a tall fall on the climb still looks like (a table, a sheer face to the rapids) is FIX.121's, which lists the Grey
  Mountains climb as one of its places. A new line seen there after a bake is a new ticket against the planes stage.
