---
id: "BAKE.237"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# BAKE.237 — Convert the 133 dwarf-site hand lines to the exact form and lower the legacy ceiling back to 402
## Goal and scope

Request: the user, 2026-12-28 12:25, to the Bake session: "Allow 535 for now": the dwarf halls go into the day's bake, the lines are converted from the baked world and the ceiling is lowered back.
Outcome: the 133 legacy lines that FEAT.844/849 added to data/overlays/readings.json are exact anchored lines with equal placement; tests/hand_lines_legacy_ratchet.json is 402 again.
Constraints: ADR 0210; docs/manual/curate-rooms.md.

## Acceptance

- The count of legacy hand lines is at most 402 and the placed pieces of the 50 rooms are where they were.

## Validation

tests/test_hand_lines_legacy.py; tools/props_placed_dump.gd then tools/props_freeze.py, dumped again to show equal placement.

## Handoff / resume

Updated: 2026-12-28
Next action: after nb5 is on main, dump, freeze, dump, lower the ceiling.

## Note 2026-12-28

2026-12-28: tried on the engine's record: 177 lines convert, 358 legacy lines left (limit 402). Undone on purpose: freezing now would fix torches across piers. Waits for the final pier clearance of FEAT.844/849 (session 01a2ba4d); then dump, storage/topics/house-kit-1228/bake237.py apply, dump, compare on fix/hand-lines-237-1228.

## Note 2026-12-28

2026-12-28: converted on the dwarven session's final version: fix/hand-lines-237-final-1228 @ 8ab4906676 (177 lines, 358 left, ceiling 402; gate passed; review: the data edit is sound). Placement NOT yet proven: hand lines reach the game only through a bake, so the dump taken today shows the old lines. After the bake: tools/props_placed_dump.gd on the 50 rooms (storage/topics/house-kit-1228/bake237.py rooms), then bake237.py compare storage/ered1228/placements.json.gz NEW: expect 341 hand rows and 0 differences before it lands.

## Note 2026-12-29

Dumped after nb10 (main 00cbffb4b0) and compared with the record of 2026-12-28 15:55: not 0 differences. Of 486 copies, 72 columns in 18 rooms stand on the same places but are taller (for example 4.5 to 5.68), and one room (server id 12295510) has its 14 boulders dealt anew, 10 of them on the old places. Everything else is equal. Whether the taller columns follow a landed change of the halls' ceilings is not checked. List: storage/topics/house-kit-1228/bake237-nb10.txt.

## Answer of the dwarven session

The higher halls are deliberate (ff8b31f568); the columns were then fitted to the vault ribs on purpose (1b82665e20, 3e12b4d388). A change of height alone with the feet in place is not a lost prop. Of the listed changes only the 14 boulders of room key 12295510, dealt anew, are not named by the answer.

## Audit 2026-12-30

Done: 8ab4906676, the ceiling is 402. 14 generated boulders in room mume:12295510 lie differently, not explained. <storage>/bake-improve-1230/audit/E.md

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.
