---
id: "FIX.1577"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "how far each listed bridge end closes the way, before and after"}
topic_plan: "self"
fast_check: "cave_mouths_smoke"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1577 — A bridge's solid end may stand in an ordinary way out of the room under it (12826, 12833, 38154, 96425, 98125)
## Goal and scope

Request: found while fixing FIX.1533, 2026-12-23; not reported by the user. The rule is FIX.1533's: a bridge's piers and walls
never stand in a drawn way out of the room under it. FIX.1533 cures only openings drawn in a bridge's end; the lead asked for
the rest as one ticket.
Outcome: each side below is looked at, and where the bridge really stands in the way, the way is free. A side that is fine is struck out.
Depends on: FIX.1533 (`BridgeFace`, the measure).
Constraints: ADR 0332; a bridge look the user chose is not swapped.

Fact and owner: `bridge.pier_face` (`src/runtime/rooms/bridge_face.gd`)

Measured by a Godot census over the baked map (57 rooms straight under a bridge). "Solid" is how far in from the bank the bridge's
end closes a way 1.6 wide and 1.9 high, in units of a 16 unit deck. Listed where the bridge also has an exit on the way's side.

| Room | Bridge | Solid | Floor under deck | Sides | Bridge model |
|---|---|---|---|---|---|
| 12826 | 12637 | 5.03 | 3.50 | west to 12825 (shallow) | br1219_ruined_stone |
| 12833 | 12637 | 5.69 | 1.21 | west to 12832, east to 12834 (field) | br1219_ruined_stone |
| 38154 | 34389 | 7.99 | 2.30 | south to 38158 (shallow) | none named |
| 96425 | 96230 | 6.35 | 2.99 | north to 96402, south to 96424 (water) | br1219_stone_arch |
| 98125 | 111275 | 7.50 | 0.50 | west to 98121, east to 98049 (forest) | none named |

Not known: the measure runs along the deck's length and does not say which side of the room that is, so a side may be a false
alarm. No picture was taken. Two bridges stand very low over their room (12833: 1.21, 98125: 0.50), where the cause may be the
floor heights, not the piers.

## Acceptance

- For each side above: walking out that way, no part of the bridge stands across the way, or the ticket says why the side was fine.
- The bridges keep their looks, and FIX.1533's opening at 11595 north stays free.

## Validation

- Fast: `tests/cave_mouths_smoke.gd`, extended by a rule for ordinary ways once the cause is known.
- Deep: the same census over the real map, and one picture per side when pictures are wanted.

## Decisions and evidence

- Measurements above: main `4b883223d7` plus FIX.1533, 2026-12-23.

## Handoff / resume

Updated: 2026-12-23
Implemented: nothing yet
Next action: find for each side which way the deck runs, and drop the false alarms
Blockers / unverified: whether any of these sides is really blocked

## State 2026-12-24

96425: false alarm (its ways run across the deck). 98125: false alarm (a ferry; BridgeFace measured a bridge that is not drawn). 12833: a floor fault, FIX.1663. Open: 12826 west and 38154 south; the census saw no drawn deck, only pictures can tell. The worker's picture run was refused by the permission system on 2026-12-24; asked of the user. Views wanted: eyes 270 and orbit at 12826, eyes 180 and orbit at 38154, doors open, hour 13.

## Note 2026-12-24

2026-12-24 19:08: the six pictures of 12826 west and 38154 south were taken back unrun (the user: only pictures nobody can work without). The ticket waits for them: tools line in storage/topics/bugfixing-1223/shots-1577.sh; nothing in the way = close.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: 12833 via FIX.1663; 12826, 38154 undecided. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
