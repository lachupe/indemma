---
id: "MAPEDIT.1831"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "One hidden iron door between adjoining rooms. Rope reaches the pool without revealing the passage below. Slab ends line up."}
topic_plan: "self"
fast_check: "Solve after MAPEDIT.1811, compare all 16 moves, directed contacts, slab, cave width, closed walls and all arrivals."
deep_check: "Verify the shared iron door and complete chase route, shaft occlusion, clicks and arrival with both cameras in the next matching package."
---

# MAPEDIT.1831 — Tharbad sewers — join the southern approach to the Hidden Pit iron door

## Request

The user on room 11675 in MAPEDIT.490, 20 November 2026: “This is not done. Room 11675 is misplace somewhere east. It should be right south and all following rooms shoud also be moved where they below. THe block”. That ticket was closed as stale. Fresh evidence from High Worker on 31 December 2026 is in storage/topics/tharbad-30/sewer-high-31-plan.png (before and after schematic), sewer-high-31-result.md and sewer-high-31-followup.md. Board 27dffddbfd95 and c68fb1308347. User “Use the house kit worker sessions for all implementations. Give it full and strict execution plans, review its work. You are the architect!”

## Acceptance

- Join 11675 north to 11676 south at a single full shared wall. Conceal both faces until discovery. Keep the stairs, pit, narrow tube, red trick and one-way green arrival unchanged.
- Move the sixteen rooms below only. Keep each area. Turn 11669 to 20 m east–west by 16 m north–south. Require a 12 × 16 m common area for the slab with 11670 and an 8 m join to 11668. Keep 11668 full size and 11667 below it.
- Rope 11686 down still lands in 11687. The shaft ends in darkness and must never create a hole, sightline, selection or arrival in 11674 underneath. Leave walls closed between 11675 and 11700, 11644 and 11668, and 11644 and 11669. Preserve the one-way bridge fall and chute to 11696.
- Preserve 116 dungeon rooms, 256 outgoing directions, all seven directed frame crossings, heights, flags and world return points. No source exits, artificial corridor, new reverse link, collision shortcuts or camera changes.

## Validation

Capture rooms: 11675, 11676, 11686, 11674, 11687, 11670, 11669, 11668

Dependency: first land MAPEDIT.1811 and use the matching cellar layout and ways. Until then this is approved for planning only. Use a separate House Kit checkout after that dependency clears. Southwest x y, width and depth in 16 m cells, then local level in space:the-dungeons-of-tharbad. Confirm before values against landed data.

| Room | Before | After |
|---|---|---|
| 11675 An Ascending Passage | 228.5 −187.5 1 1 L1 | 223.5 −189.5 1 1 L1 |
| 11674 An Ascending Passage | 228.5 −188.5 1 1 L1 | 223.5 −190.5 1 1 L1 |
| 11673 A Slimy Platform | 228.5 −189.5 1 1 L1 | 223.5 −191.5 1 1 L1 |
| 11671 A Dark and Rank Landing | 228.5 −190.5 1 1 L1 | 223.5 −192.5 1 1 L1 |
| 11697 pool west | 227.5 −190.5 1 1 L1 | 222.5 −192.5 1 1 L1 |
| 11670 pool east | 229.5 −190.5 1 1 L1 | 224.5 −192.5 1 1 L1 |
| 11672 tunnel | 228.5 −191.5 1 1 L1 | 223.5 −193.5 1 1 L1 |
| 11692 tunnel | 227.5 −191.5 1 1 L1 | 222.5 −193.5 1 1 L1 |
| 11691 bridge | 226.5 −191.5 1 1 L1 | 221.5 −193.5 1 1 L1 |
| 11690 tunnel | 225.5 −191.5 1 1 L1 | 220.5 −193.5 1 1 L1 |
| 11689 tunnel | 224.5 −191.5 1 1 L1 | 219.5 −193.5 1 1 L1 |
| 11688 tunnel | 223.5 −191.5 1 1 L1 | 218.5 −193.5 1 1 L1 |
| 11687 A Dark and Murky Pool | 223.5 −190.5 1 1 L1 | 218.5 −192.5 1 1 L1 |
| 11669 A Deserted Cave | 229.5 −191.5 1 1.25 L0 | 224.0 −192.5 **1.25 1** L0 |
| 11668 A Storage Cave | 229.5 −192.5 1 1 L0 | 223.5 −193.5 1 1 L0 |
| 11667 An Old Treasure Cave | 229.5 −192.5 1 1 L−1 | 223.5 −193.5 1 1 L−1 |

The architect reproduced the geometric comparison against both cellar baselines. With the new cellar, aligned directions rise from 242 to 243. Both directions at the iron door align. Only the one-way rope landing becomes remote. Validate the real placement, frame fit and ways before accepting. Keep unrelated hand lines intact and record the superseded entries for 11674, 11669 and 11668. Undo by reverting only this spec and its scoped hand-layer changes.

Before Godot return the pushed SHA, solved room differences, openings and route evidence for two independent reviews. No standalone bake. In the shared package verify the loaded cave mesh, hidden and revealed door both ways, slab ends and return journey. Include the rope descent in both cameras. The map camera may briefly pass over already discovered 11674. Undiscovered rooms must stay hidden. No client change authorised by this ticket.
