---
id: "FIX.65"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.65"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1988-2013"
closed: "2026-11-02"
---

# FIX.65 Fornost's west gate: a door standing alone with open gaps left and right

## Current triage

Fornost gate/door code partly fixed; remaining door opening/wall/model presentation must be checked.

Evidence: ["TODO.md:1988 (live snapshot 2026-10-12)"]

## Night havens pass (2026-10-15, mume-da/night-havens)

Re-checked on origin/main 6a41807b8; every case of the record is built as asked and held:

- tests/town_sides_smoke.gd (green tonight, 72 checks) holds each named side as a wall up to its opening from both
  rooms, read from the meshes built on the side (wall_cover()): Fornost, The King's Road by the Palisade (102568) west
  and Gate in the Palisade (3902) east and west; the Grey Havens, Back Yard (1686) south and 1685 north; Bree, Westhill
  Way (117677) west and the house door on its north side (117676 north); and map-wide that no town room's door is built
  as a free door (0 in 37 towns; 19 before).
- Off-screen captures tonight (xvfb, the shipped layers; /home/aza/mume/storage/captures-2026-10-15/night-havens/): off-screen-backyard.png
  shows the Back Yard's south archway in a wall running corner to corner; off-screen-fornost-west-wide.png the King's
  Road by the Palisade with the palisade walled on both sides of the passage; off-screen-westhill-wide.png Westhill Way
  walled along its north side.
- The record's open questions were answered by the user on 2026-10-04 (keep 105464 west, 9093 north and 17805/17221
  as their words have them); nothing is left to build.

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1988–2013

- **FIX.65 Fornost's west gate: a door standing alone with open gaps left and right** (F H · U H · I M · C S) *the user,
  screenshot 2026-10-04, The King's Road by the Palisade (#102568, 215,-6)*: its west exit leads out through the
  palisade to Gate in the Palisade (3902). The side is drawn as a door piece in the middle with nothing either side of
  it, so the town's edge is open there. A side with an exit must be closed apart from the opening itself: the
  palisade (or the town's wall) runs up to the gate on both sides. Look at how a door's side builds its wall pieces
  beside the opening (src/runtime/rooms/room_sides.gd build_segments/build_side, MapPresentation.boundary(), the "open across
  half the side" case for ways under the sky) and at the 2.1b moves round this room; count such sides headless.
  **Both ways** *the user, 2026-10-04*: the Fornost cases are general; fix the rule or drawing code that produces them
  and also move the actual rooms as hand data where that applies.
  **Same in Bree** *the user, screenshot 2026-10-04 at Westhill Way (#117677, 238,-102)*: along Westhill Way's north
  side the doors of the houses there stand as lone door pieces at the street's edge with open gaps beside them and no
  wall round them. So it is the general case of a side with a door: the wall must run up to the door on both sides.
  **And a doorless way with words for an opening** *the user, 2026-10-04, Back Yard (#1686, Grey Havens, only exit
  south: "a small yard ... left open by the surrounding houses ... A low archway leads out to the street to the
  south")*: the yard is drawn open on its south side, with the archway standing near the middle and no wall round
  it. Not the right case: a way the words give an archway (or gate, door) is a wall with that opening, even between two
  open town rooms; the "open across half the side" rule for ways under the sky must not apply when the words name an
  opening. The yard's other sides face houses (closed).
  - Open questions (readings-FIX65, 2026-10-04): (a) 102568's words ("a passage through the wooden wall which lies just
    west") now wall its west side with a passage, and Gate in the Palisade (3902) west is the gate's wall: two walls a
    cell apart. Keep both, or is 3902 itself the passage (then 102568 west stays open)? (b) A Small Obliterated House
    (9093, FIELD) "leaving a large breach in the wall" north is now a stone wall with a gap in a field ruin: right?
    (c) Lethorien's tree house (17805 north / 17221 south) "the opening in the north wall" is now a wall with an
    opening between the alcove and the living area: right, or should a tree house stay open?
  **The user, 2026-10-04, on the three doubtful hits (105464 west, 9093 north, 17805/17221):** keep them drawn per the
  description; their origin goes into FEAT.1's developer room panel.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin, mume-da/night-havens. No change tonight; the cases hold (town_sides_smoke) and look
right off screen. Left needs-verification for the user's own look in the game: 102568 west (Fornost's west gate),
1686 south (Back Yard, Grey Havens), 117677 and 117676 (Westhill Way, Bree). Close it on that look.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
