---
id: "FIX.2256"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2256 — Roomless cells inside a city block lie as bare gravel
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Finding, 2026-12-29

## Problem Small cells enclosed by the rooms of a city block hold no room. They show as bare ground inside the block: gravel in the Grey Havens, where it was seen in pictures. Found while working on the Havens roofs (branch fix/havens-roofs-1229). Nothing is built under this ticket yet. ## Rule used to find them Per space, storey 0, flood fill on a grid of 1/16 cell over the baked room rectangles (rooms.json.gz, frames of edges.json.gz). A cell counts when all of these hold: - it touches no room rectangle and does not reach the outside of the frame; - its area is 0.25 to 6 cells; - at least 75% of the rooms bordering it (counted by room, not by length of boundary) have floor terrain CITY or ROAD; - at least one bordering room states a wall kit. Result: 19 cells (7 Grey Havens, 7 Tharbad, 3 Fornost, 1 Ost-in-Edhil, 1 space antti-s-summer-cottage-near-warrens in Valinor). The same 19 on the main and integration worlds. ## The cells Centre in cells (x, y), area in cells, bordering rooms, ground at the centre as baked (height in metres, cover layer). The ground was sampled at the centre only. | # | place | centre | area | bordering rooms | ground | |---|-------|--------|------|-----------------|--------| | 1 | Grey Havens | 40.88, -88.03 | 1.19 | 1641 1642 1669 1670 1683 1684 1687 | -0.02 gravel | | 2 | Grey Havens | 37.97, -87.03 | 1.00 | 1650 1651 1654 1674 1675 | -0.02 gravel | | 3 | Grey Havens | 41.85, -85.42 | 1.94 | 1679 1680 1685 1686 1688 1689 | -0.02 gravel | | 4 | Grey Havens | 44.22, -85.19 | 0.34 | 1635 1636 1637 1697 | -0.02 gravel | | 5 | Grey Havens | 43.97, -83.59 | 0.81 | 1615 1616 1621 1677 1678 1698 1699 108329 | -0.02 gravel | | 6 | Grey Havens | 41.97, -83.03 | 1.00 | 1666 1677 1689 1701 1702 | -0.02 gravel | | 7 | Grey Havens | 21.97, -77.03 | 1.00 | 1760 1761 1766 1775 1776 1777 | -0.02 gravel | | 8 | Tharbad | 212.97, -196.03 | 1.00 | 11506 11508 11513 11516 | -0.02 gravel | | 9 | Tharbad | 214.97, -196.03 | 1.00 | 11502 11504 11515 11516 | -0.02 gravel | | 10 | Tharbad | 210.97, -195.03 | 1.00 | 11509 11511 11512 11517 11518 11520 | -0.02 gravel | | 11 | Tharbad | 214.47, -194.03 | 2.00 | 11499 11514 11515 11522 11524 11525 | -0.02 gravel | | 12 | Tharbad | 211.30, -191.70 | 3.00 | 11530 11555 11556 11560 11561 11562 11564 | -6.10 worn ground | | 13 | Tharbad | 214.30, -191.36 | 3.00 | 11524 11526 11530 11531 11532 11533 11534 11578 | -4.60 gravel | | 14 | Tharbad | 214.64, -188.95 | 1.50 | 11528 11532 11533 11537 11539 11541 11542 | -0.02 gravel | | 15 | Fornost | 222.22, -9.03 | 0.50 | 3879 3888 3890 108515 | -0.02 short grass | | 16 | Fornost | 218.72, -6.03 | 0.50 | 3896 3898 3916 3925 95679 | -0.02 short grass | | 17 | Fornost | 216.22, -5.28 | 0.25 | 102571 102574 102579 102593 | -0.02 short grass | | 18 | Ost-in-Edhil | 281.97, -196.03 | 1.00 | 13361 13364 13367 13370 | -0.02 worn ground | | 19 | Valinor (antti-s-summer-cottage-near-warrens) | -17.03, -109.03 | 1.00 | 113227 113307 113308 113311 | -0.02 short grass | So not every cell is gravel: Fornost and Valinor lie as short grass, Ost-in-Edhil as worn ground. Tharbad 12 and 13 lie 4.6 m and 6.1 m below the streets; why was not looked into, so check them before anything is set on them. ## Proposal (by culture, not built) - Grey Havens (1 to 7): a garden or a paved court, from our existing parts and ground scans, chosen by the words of the bordering rooms. - Elsewhere (8 to 19): a yard, in the culture of the bordering houses; a ruined town keeps a neglected one. - Exits, coordinates and levels do not change, and no cell gets a way in. No kit walls on open land. - The rule belongs in the bake (every such cell, not a list of 19); the list above is the check. ## Cause of the gravel A cell with no room takes the ground of its neighbours' terrain: CITY and ROAD give gravel (ground_layer in bake/side_pieces/frame_land.py). That explains the gravel cells; the other covers were not traced.
