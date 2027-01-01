---
id: "MAPEDIT.1811"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "North then down enters the dungeon from the inn. The hidden cellar trapdoor aligns with the sewer entrance without moving the city staircase."}
topic_plan: "self"
fast_check: "Compare solved cellar, aligned trapdoor, unchanged room positions, frame seat and directed graph."
deep_check: "Check the descent and return with the trapdoor hidden, known and open in both cameras in the shared package."
track: "House kit"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
landed: "1c45ccaf3d59 2027-01-01"
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# MAPEDIT.1811 — Tharbad sewers — align the hidden inn cellar trapdoor over the sewer entrance

## Request

“Will you start the sewers redesign after tharbad upper part?” and “Yes, move the staircase into the city. Sewers start N D. Keep going through the plan.”

## Acceptance

- Preserve the city staircase from MAPEDIT.1591. North from the bar, then down into the cellar, must put the player in the dungeon. Keep the trapdoor to the sewer entrance hidden until discovered. Its return leads back up to the cellar.
- The cellar currently sits below and five cells of travel away from the sewer entrance. Test the architect’s proposed one-room move. Preserve all other positions, including the world location of the frame, return point, pit, spiral and one-way passages. No automatic exit fixes or changes to the map seed.

## Validation

Capture rooms: 11532, 116474, 116475, 11709, 11710

Compare the solved upper city with the proposed layout. Keep 116 dungeon rooms, 256 outgoing directions and all seven directed frame crossings. Require 31 vertically aligned directions instead of 29, no losses and no other moved rooms. Test the closed, hidden and open states and both directions along the descent in both cameras in the scheduled package. No live character.

## Edit and acceptance

House Kit only, after MAPEDIT.1802–1804 handover. Tharbad reshaping owns architecture and review. Use tools/place_by_hand.py for the cellar local position. Southwest corner and size in 16 m cells, then local level. Preserve the existing dimensions.

| Room | Current | Proposed |
|---|---|---|
| 11532 Bar | city 214.5 −190.5 0.75 1 0 | same |
| 116474 Staircase | city 214.5 −189.5 1.375 1 0 | same |
| 116475 Cellar | dungeons 227.5 −187.5 1 1 1 | dungeons 224.5 −191.5 1 1 4 |
| 11709 Sewer entrance | dungeons 224.5 −191.5 1 1 3 | same |
| 11710 Tunnel | dungeons 224.5 −190.5 1 1 3 | same |
| 11711 Junction | dungeons 224.5 −189.5 1 1 3 | same |

The design and boundary audit are in storage/topics/tharbad-30/sewer-architecture.md. Same 116 rooms checked against af8875f31c. First prove frame anchoring, floor and lid clearance, and the unchanged world return. If the proposed position changes another room or moves the parent frame, report measured effects before proceeding. Reverting the scoped hand edit and its spec must restore the prior local position. The designated writer refreshes found in the planned landing.

## Result and handoff

Planned. No sewer implementation, bake or visual acceptance yet.

## Note 2026-12-30

Architecture preflight at c633952e16. See storage/topics/tharbad-30/sewer-entry/{decision,seating}.md and sewer-architecture.md final section. The 16 m cellar fits 4.6 m above 11709 with all other playable rectangles unchanged. Automatic projected scale triples. Runtime uses a portal. Preserve playable rooms, entrance and return points, verify projected party positions and clicks. Await matching upper package for vertical seating evidence before committing the separate hand edit. No forced scale or additional hole.

## Note 2026-12-31

31 Dec: back from Bugfixing to House kit. The executor stays session 6f05406a (House kit worker), who accepted it on the board (61df847b6d27); it waits for the baked ways of the upper city. MAPEDIT.1830 (walls) is a separate ticket.

## Handover 2026-12-31

Not started; waits until Tharbad's upper city (c633952e16) is on main. Handover in <storage>/topics/raised-decks-2457/HANDOVER-1231.md.

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.
