---
id: "FIX.475"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.475 — Farm and pasture gates drawn as a stone wall with a secret slab: a fence line with a wooden field gate
## Goal and scope

The user, 2026-11-12 (via New Coordinator): 174 Worn Trail, side south.
- Its words: "a gate is to your south, probably the entry into a small farm ... you will reach a cosy home after crossing what appears to be a pasture" (drawn: "gate south: farm gate wood").
- In the game: a dark stone wall with the door as a small grey square. Opened, only the square moves and the wall stays: no way through.

A gate between two unbuilt outdoor rooms is a fence line with a wooden field gate whose opening is the whole passage. Owned by the sides/door track: the bake's side kit and door leaf decisions (bake/side_*.py, edge_table.gd, kit_face.gd, side_pieces.gd: New Worker's files).

## Acceptance

- 174:south and the other gate sides between two unbuilt outdoor rooms with no wall in their words: a fence line (or the hedge the words give) with a wooden field gate, no stone kit.
- A gate the words name openly ("a gate is to your south") is drawn as a gate even where the exit is HIDDEN. HIDDEN decides discovery, not a secret slab in a wall.
- Opening the gate opens the whole passage.
- Gates inside built places (cellars, halls, city walls) keep their kit.

## Validation

Preview bake plus a capture of 174 south (closed and open), and a recount of the classes below on the preview's edges.json.gz.

## Decisions and evidence

The user's rule (2026-11-13, via New Coordinator): "Dropping here a wall comes completely out of nowhere and breaks everything. Sure, words decide. If the exit is a fence or a gate - pick one. I prefer the outside one."
- An exit is never drawn as an impassable wall; its opening is a real passage.
- Words decide the look. Where the two rooms' words differ (fence or gate), the outside room's words win; where neither says wall, it is a fence or a gate, never stone.
- HIDDEN never makes a named gate a secret slab.
Code: MapPresentation.door_look(): a gate or a fence the words name (FENCE_WORDS, data/vocab/room_words.json) is built in no kit (built_look() fence). Before, the region's culture kit (WallKitRule.kit_for: Mannish over the farms) made a nameless way stone. DoorLook.found_of(): a gate the reading names is no found slab.


Read-only, data/world/edges.json.gz of main 48f509adb. There are two causes:
1. The wall. Both rooms (a trail and a pasture) have `built: False` in `kit_a` and `kit_b`, yet `cause: stone`, `kit: mannish`, doorway `wallkits/mannish/gate`. The side falls back to the Mannish stone kit. The 16 hedge sides with a gate read already get `field_gate`.
2. The leaf. The exit is HIDDEN, so the door is a secret one: "a slab flush with the built wall it is hidden in" (`leaf: slab`, `found_leaf: stonedoor`). The result is a wall with a small square.

Counts, of the 179 sides whose reading is a gate:
- 30 gate sides between two unbuilt land rooms carry the stone kit:
  - 14 a secret slab (174, 1581, 1583, 2447 ...);
  - 11 a timber gate in a stone wall (21907, 78446, 98672, 110445 ...);
  - 3 an iron gate;
  - 2 a hidden iron gate (573, 18346).
- 5 more lie between land and an unbuilt city room (2538, 21270, 21954, 117630, 120214).
- 26 stone-walled gate sides have farm or pasture words in their rooms. Examples: 573 Grazing Fields; 1583 Small Pond -> 1589 Paddock; 4748 A Small Yard (3 sides); 9191 -> 9192 Wooded Pasture; 9574 Animal Paddock; 117222 Abandoned Farm (2); 119164 Gates of a Ruined Farm.
- 35 secret slabs sit on gate reads. Those inside built places may be right; the 14 between two unbuilt land rooms are not.
- Not counted as wrong: the gates under ground or indoors in stone (cellars, halls).

Also check the user's "only the square moves, the wall stays": does a slab's opening cut the wall at all?

## Handoff / resume

Updated: 2026-11-12 (Europe/Berlin)
Commit: fix/dock-miniature (FIX.475 commit)
Implemented: door_look() fence rule, found_of() gate rule (not yet run in Godot)
Validation: none yet
Next action: edge bake + recount of the classes above; capture 174 south closed and open
Blockers / unverified: whether HIDDEN gates should still be drawn closed; the slab opening's cut

## Update 2026-11-15

feat/224-entrances-joint's RC3 (c59efd1d7), which carried this ticket's reading gate rule, is dropped: FIX.512's DoorLook.seen_leaf() on main covers it (doors census a_read_hidden 0). The other commits of that branch: FEAT.224's update of the same day.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: bcd3004db (2026-11-22) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: FIX.512 seen_leaf; 7896a22ce6 board in yard course is its field gate; unstaged 12-02
