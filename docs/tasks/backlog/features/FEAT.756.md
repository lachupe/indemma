---
id: "FEAT.756"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.756 — Battle line: sides, tanks in front, casters, shooters and assisters behind, the rescued thrown back
## Goal and scope

Request (the user, 2026-12-24, in the crowd review):
> About battlelines, in general yes.
> If possible, we need to show who is "tanking"
> Tanks, who get hit, stand in the front.
> Casters, shooters, assisters, stand behind.
> The other important concept - who is engaged and who is not.
> Who gets rescued, is thrown behind the lines.
> Who hits, or gets hit, gets engaged.
On the recommendation "Sides: yours on your half, the enemy opposite, and a third side on the flank. Fighters meet in the middle.": "agreed".

Outcome: in a fight each side keeps its half of the playable area and faces the other. Rows inside a side: tanks (someone fights them) in front, those who hit but are not hit behind them, casters and shooters behind those, the not engaged at the back. A rescued one goes behind the line, the rescuer takes the front.
Depends on: FEAT.757 (one floor for fighters), FIX.1640.
Constraints: sides are asked of FriendRules (src/runtime/session/friend_rules.gd), never decided again. A mob of no known side that attacks both is a third side. Who fights whom: Room.Chars `fighting` (RoomOccupantsFight.engaged_foe()).

Plan: [combat track](../../../plan/combat-track.md)

## Acceptance

- 13 against 13 in an open room: no one stands in the other side's half except in the front rows.
- Whoever is fought by at least one stands in his side's front row; a caster or shooter nobody hits does not.
- After a rescue the rescued one stands behind the rescuer.
- Three sides: the third stands on a flank, not mixed into either.
- Who tanks and who is engaged can be told at a glance.
- One joining or leaving moves only those whose row changed.

## Validation

Not chosen yet: a fast headless smoke on made-up floors per acceptance line, set with tools/task_index.py route at pickup.

## Decisions and evidence

- Measured 2026-12-24 (made-up floors, headless, 25 figures and the player): standing and ungrouped, 21 of 25 have their nearest neighbour on another side; in the fight the middles of the two sides are 0.1 to 0.9 apart. Probes: `<storage>/topics/crowd-review-1224/`.
- Today a rescue only plays a dodge (CombatStates.on_rescue()).
- Open: how a caster or shooter is known before the first cast or shot; how tanks are marked besides their place.

## Handoff / resume

Updated: 2026-12-24, Europe/Berlin
Commit: none
Implemented: none
Validation: none
Next action: pick up in the order of the plan
Blockers / unverified: the open points above
