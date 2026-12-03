# Trivial MAPEDITs, 2026-11-15 (branch mapedit/trivial-1115)

Sorted from the 428 open MAPEDIT records (titles, the rooms' state in the layout today, the user's 02:08 acceptance
words). Trivial = one hand operation, no new code, no design choice. Spec of this branch:
`tools/place_by_hand/hand_20261115_trivial.json`; the older specs below were edited in place (their lines carry the
ticket id and the 2026-11-15 words) so each room has one owner.

## Trivial, applied

| Ticket | Operation | Where |
|---|---|---|
| MAPEDIT.255 | swap the Whitewashed Kitchen 110540 and Large Garden 110541 in their miniature | hand_20261115_trivial |
| MAPEDIT.527 | 11897 north / 99327 south in the first cell, 11898 north / 99326 south in the second (was side by side, wrong order) | hand_20261109_tharbad_eregion |
| MAPEDIT.390 | undo the instance: `space:rope-bridge` rejected (all its rooms stand in the world) | hand_20261107_greyflood |
| MAPEDIT.393 | undo the instance: `space:deep-in-the-thorns` rejected | hand_20261115_trivial |
| MAPEDIT.230 | rope bridge 113774 squeezed into 113156's cell (113155 whole again). The ravine below the bridge is NOT done (new look) | hand_20261031_tower_hills |
| MAPEDIT.557 | Silent Peak 118660 and Along a Ridge 118659 twice as high (elevation 9.2 / 4.6; ways still meet) | hand_20261110_broken_road_b5 |

## Trivial by kind, nothing to do (already in the layout; the ticket waits for the user's look)

138, 144 (already instances), 462 and 495 (Chapman's Lane 11578 already stands one south of
the Grocery 11537), 488 and 489 (11668, 11674 already full size), 493 (11533 already moved), 498 (11493 already moved),
507-514 (Catacombs storeys and squeezes, batch 1107-b), 451 (height statements), 465-467 (height statements).

## Trivial kind but skipped (why)

| Ticket | Why |
|---|---|
| MAPEDIT.774-789, 807-812, 813, 830, 832, 795, 821, 566, 567 | another worker owns them (mapedit/batch-1115, arch agent) |
| MAPEDIT.768 (add 12340 to the hidden village) | 12340 was held out of the instance on purpose (9c743697a: its cells get no ground); the user's word needs that decision first |
| MAPEDIT.572 (12855 and 12856 one instance) | changes the instance entrance (way in stands west of 12855); entrances are not trivial |
| MAPEDIT.755, 725 | rooms named only as "eastern rooms" / "E N": which rooms and which cells is a reading, not an operation |
| MAPEDIT.463, 464, 474, 484, 486, 490, 494, 501, 504 | Tharbad rooftops / dungeon / north gate: overlapping tickets (463/464/494/566/567/821 move the same rooms in opposite directions) or an unstated target |
| MAPEDIT.252 | 113385 and 112620 "next to each other": the stair room's way down (113384) would no longer meet; needs the user's choice which of the two moves |
| MAPEDIT.621 | the move was done; the new fault is a transparent floor (a bug) |
| MAPEDIT.443, 460 | acceptance words unclear ("not sure", "still an instance" with no room) |
| MAPEDIT.535 | flicker bug, not a placement |

## Not trivial (why)

- Walls, open sides, exits that look walkable or blocked, openings, archways without walls, missing doors, secret/stone
  doors, palisades (e.g. 111, 114, 130, 143, 145, 180, 232, 234, 259, 261, 345, 349, 369, 382, 403, 406-411, 452, 457,
  458, 470, 480, 481, 523, 600-603, 614, 624-642, 677, 690, 696, 700, 703, 713, 718, 728, 732-751, 753, 763-765, 777,
  790, 791, 800-801, 803, 806, 810, 817-829).
- Instance entrances, their look and place (177, 195, 225-229, 247, 248, 254, 361, 362, 392, 472, 473, 539, 561, 562,
  606, 620, 635, 639, 743, 771, 814).
- New models, props, kits (178, 193, 198, 206, 211, 262, 315, 356, 515, 558, 619, 668, 683, 706, 708, 726, 729, 731,
  758, 761, 815, 816).
- Terrain, water, heights, floors, hills, cliffs, trails, bridges, piers, sinking characters (76, 77, 120, 142, 162,
  165-169, 196, 197, 199, 204, 214-217, 235, 237, 258, 260, 270, 312, 319-322, 328-331, 348, 350, 355, 366, 373, 405,
  413, 415, 449, 453, 469, 475, 477-479, 482, 483, 492, 499-503, 505, 506, 536, 542-548, 570, 574, 575, 577-581, 588-598,
  645, 652-663, 674, 680, 681, 684, 692, 704, 705, 710, 719-724, 727, 730, 736-738, 752, 756, 759, 760, 762, 766, 767,
  769, 772, 778, 789, 792-794, 797, 799, 802, 804, 805).
- "Why is X drawn wrong" questions and research (9, 183, 184, 193, 194, 200-201, 212, 231, 246, 249-251, 269, 386-389,
  399, 422, 456, 471, 485, 487, 491, 496, 497, 509, 517, 524, 533, 559, 615, 616).
- Old Portal-model reminders and broad reworks (31, 66, 84, 85, 93-104, 170, 568).
