---
id: "FIX.68"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.68"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1938-1950"
closed: "2026-11-02"
---

# FIX.68 An archway the words say leads somewhere stands loose in the room instead of being the exit's doorway

## Current triage

Loose text archway vs actual doorway placement remains; avoid adding freestanding duplicate.

Evidence: ["TODO.md:1938 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1938–1950

- **FIX.68 An archway the words say leads somewhere stands loose in the room instead of being the exit's doorway**
  (F H · U H · I M · C M) *the user, screenshot 2026-10-04, Bree's Entrance Hall (#120172, exits east with a door and
  west)*: the prop "Archway (worked)", read from "...a low archway, beaming warm light, leads to a bigger ...", stands
  free in the middle of the room. The user: "The archway literally states that it leads to a bigger room, so the
  archway is a DOORWAY ... This should be fixed across the map." An archway, gate, door or opening whose words say it
  leads somewhere (leads to/into, opens onto, through which) is the doorway of the exit it leads through, on that side
  (the exit whose room matches "a bigger room", or the only exit without a door), drawn as that side's opening, never a
  free prop. Fix both ways (the user): the prop rule (data/props/rules.json, the readings, docs/props.md "sided" kinds,
  3.10's "a gate or door that the words put on one side is not a sided kind") and the rooms' readings already shipped;
  count across the map how many such props stand loose. Owner: the prop rules sit with Map Analysis (Y.4, FIX.48) —
  agree with them before changing them.
  Also Back Yard (#1686, Grey Havens): its archway now stands on the south exit's line but with no wall round it
  (FIX.65 has the side's part).

## Handoff

### 2026-10-15, night-ways (branch night/ways): already fixed, no change

The rule landed on 2026-10-04 (20a69da8, landed 836b1356; CHANGELOG of that day): tools/found_gd/rooms/room_props.gd
(DOORWAY_KINDS, LEADS_PATTERN / THROUGH_PATTERN, doorway_side(), ~339) makes an archway or portcullis whose words say it
leads somewhere the doorway of one way out: on its side, drawn by the exit's door, or left out where the side is
unclear; never loose. tools/readings_props.py does the same for the readings, and data/overlays/readings_props.json
was regenerated then. tests/props_smoke.gd holds Bree's Entrance Hall (120172: the west doorway, nothing loose) and
prints the map-wide count ("doorways and sides (FIX.68)"); it is in tonight's gate. The Back Yard (1686) wall part is
FIX.65's (4d47fa6c8: a door or a named opening is a wall up to the opening on both sides).

Status needs-verification (the look was never seen): Bree's Entrance Hall 120172 (the archway in the west doorway),
Marble Archway 17262 (@west), An Antechamber 6166 (@west), A Cavern 9360 (@north); the six left out as unclear (4590,
8037, 96683, 113224, 113257, 113259) have no archway at all, which the user may want to judge.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
