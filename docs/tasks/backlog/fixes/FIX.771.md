---
id: "FIX.771"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.771 — MMapper marks 12 rooms changed right after a plain map load (a save would rewrite the map)
## Goal and scope

The user's GUI MMapper (MMapper `mume3d` = `indemma` after the login-memory landing, indemma-libs 3ac2d64), started with
`Auto load=true` on the store map `maps/nazgum-faine-2026-11-25-78767880.mm2` and given NO input, asks on quit (Ctrl+Q):
"The current map has been modified: Rooms changed: 12. Do you want to save the changes?". So loading the map alone marks
12 rooms changed. Pressing Save (or any later save after a plain load) would rewrite the user's map with changes nobody
made. Found by the Release build session's off-screen start check, 2026-12-01; the Coordinator asked for the ticket (P2).

Owned paths: MMapper's map load and change tracking (where a load or a load-time upgrade marks rooms changed);
not the map file.

## Acceptance

- Loading a map and quitting with no input does not ask to save (no rooms changed), on the same map.
- If the 12 rooms really are changed on load on purpose (a format upgrade or a repair), that is said by name (which
  rooms, which field) and decided: either it stays and is not counted as the user's change, or it is recorded as an
  upgrade the user is told about once. Not silent either way.
- The map file on disk is never written without a save.

## Validation

The off-screen start check (Release build handover release.md section 6: xvfb-run, xcb, software GL, a copy of the
user's config and map; xte Cancel on the beta box, Ctrl+Q): after the fix the save box does not appear and the
process exits 0 by itself. A unit test in MMapper's tests for "load, no edit -> nothing changed" if the cause is in
code a test can reach. Quick gate for the ticket text.

Named checks: an MMapper unit test (in the MMapper checkout, run by ctest): load a map, make no edit, and no room is marked changed.

## Decisions and evidence

- Pictures: ~/mume/storage/tmp/mmapper-guicheck-1201b/shot2.png and s3b.png (the save box, "Rooms changed: 12");
  s3b.png is from a run with no click on the map (only Cancel on the beta box, focus on the empty group panel,
  Ctrl+Q). The run's log: out3.log beside them.
- Not yet known: whether an older MMapper build shows the same on this map (an old cause, not the login-memory
  change), and which 12 rooms. First step: list the changed rooms after load (a debug print or the change list),
  then compare with the MMapper build before the login-memory landing.

## Handoff / resume

Updated: 2026-12-01 18:50 CET
Commit: (ticket only)
Implemented: nothing yet
Validation: the observation above; the user's own config and map sha unchanged by the check
Next action: find which 12 rooms load marks changed and why
Blockers / unverified: whether it predates the login-memory landing
