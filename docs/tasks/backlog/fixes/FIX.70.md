---
id: "FIX.70"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.70"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1814-1823"
closed: "2026-10-15"
---

# FIX.70 Harlond's gate: Near a Dock into the cave instance, the Grey Havens as an elven-city miniature west of the gate

## Current triage

Harlond/Forlond hand layout implemented in stages; preserve current remaining look/shore scope.

Evidence: ["TODO.md:1814 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1814–1823

- **FIX.70 Harlond's gate: Near a Dock into the cave instance, the Grey Havens as an elven-city miniature west of the gate**
  (F H · U H · I M · C S) *the user, screenshot 2026-10-04 at Near a Dock (#104402)*. Today Near a Dock (104402, WATER,
  61,-76: "the ocean opens up to the west ... a hollow in the rocks to the south might provide a safe landing") stands in
  the cell west of Harlond East Gate (1122, 62,-76), entered from A Watery Cave (1124, 58,-77) to its south. The user:
  - 104402 belongs to the instance to the south (the watery cave's: 1124, Tunnel's End 1125 ...) and is squeezed in
    one cell north, as a cave mouth or similar;
  - 1122 stays a single room, and the cell west of it, freed from 104402, holds the Grey Havens drawn as an elven-city
    miniature (today the city is a portal instance anchored at 1122, patch:mume:10231973).
  Hand data in spaces.json; both ways (the user): say which rule put 104402 there. Open questions: "squeezed in 1n" read
  as into the cell north (61,-75, The Gulf of Lhun 104383) as part of the cave's place; confirmed by the user (2026-10-04).

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Branch: mume-da/night-waters
Commit: on this branch (the FIX.70 commit)
Found: nothing of the record is left to build. Both of the user's asks stand on main since 55dadd41d (2026-10-04,
tools/place_by_hand/harlond.json): Near a Dock (104402) is a room of the watery cave's instance (cave:hand:watery-cave,
with A Watery Cave 1124 and the cave behind it), its mouth squeezed into the south half of The Gulf of Lhun's cell
(104383 at 61,-74.75, half a cell deep); the cell west of Harlond East Gate (1122), Near a Dock's old cell, is the
Grey Havens' outside (patch:mume:10231973, its footprint one cell west of the gate), drawn since by the elven city
model (Grey_Havens_City.glb, portal_icons_smoke). The gaps noted on 2026-10-04 are closed: the hidden-with-entrance
kind (FEAT.2) was not wanted (the user, 2026-10-08: "Do not hide the entrance"; MAPEDIT.1 done and seen), and the elven
town model exists. "Which rule put 104402 there": none, MMapper's own cell (61,-76).
Implemented: a focused regression only, tests/instance_sea_smoke.gd check_watery_cave(): the Havens' footprint claims
61,-76 with no room of the world there and is anchored at 1122; the cave's anchor is 104383 and its footprint claims
61,-75 with the gulf in the cell's north half.
Validation: instance_sea_smoke green (the new checks pass on main's data; nothing drawn changed).
Blockers / unverified: none for this record. The shore round it is FIX.69/FIX.112.
Proposed TODO / changelog text: FIX.70 closed: Harlond's gate stands as asked (Near a Dock in the watery cave's
instance with its mouth in the gulf room's south half, the Grey Havens' city model west of the gate); a regression
check pins it.
