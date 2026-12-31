---
id: "FIX.2463"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "9a599cea59", "verdict": "land", "check": ["test_wall_owners.py"], "source": "<storage>/reviews-1230/review-2463-garden-path.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.2463 — House walls stepping down Rivendell's garden path belong to no house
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

## What stands there, measured

Picture: storage/topics/raised-decks-2457/user-1231-stepped-walls.webp (first person from 105221, looking east). The gabled house is Finglorion's Hidden Workshop 105252, a building of its own. The stepped wall to its right is side rest:east/105227#0: the closed east side of the garden path 105227 (Path towards the Northern Part of Elrond's Home). 15 height steps over 16 bays of the kit rivendell (bay-plain), about 0.57 lower every 4 m, 8.5 m in all, over 64 m. No room and no building stands behind it. No house plan, no foundation, no roof: it is a room side dressed in house pieces, one bay at a time, each seated on the sloping ground. The path's words: "A narrow path curves itself around larger bushes, groups of trees and statues made of white marble". readings.json already calls it outdoor under the open sky (FEAT.763, 2026-12-24). MUME's flag INDOORS stands in the baked frame row; that this flag chose the walls is likely, not traced. FEAT.763 then sloped the ground under it, as the user asked. Census on the baked world (storage/topics/raised-decks-2457/stepped_walls.py, stepped-walls.json): 2387 sides wear house bays, 9 have two or more steps going one way along a run, 8 of them in Rivendell. Five have no building room on them: 101335 east (vineyard lane, 13.1 m), 105227 west (9.0 m), 105227 east (8.5 m), 8044 east (2.3 m), 104152 west (0.6 m). Limit: a run that goes up and down is not counted. Principles missed: ADR 0501/0505 and house-kit-track (one plan, one datum, foundation measured, then walls); city-house-implementation: a slope steps the FOUNDATION. The migration counted old pieces replaced side by side and never asked whether a house stands there. Proposal: (1) 105227 east: no wall, planting, trees and white statues from its words on the bank. (2) 105227 west: only the real houses beside it keep walls, each level, on its own foundation; garden between them. (3) 101335 east: check against the vineyard frontage already prepared. (4) 8044, 104152: read, then the same choice. (5) A check before every bake: house bays only on a side of a building with a plan, and never two base heights in one run. Needs a bake for (1) to (4); nothing changed yet.

## Correction: the cause

The walls come from a hand line, not from MUME's INDOORS flag: data/overlays/layout_hand.json states wall_kit rivendell_wall on 105227. The flag was only a guess in the first note. The same kit was given to seven other open yard and path rooms of Rivendell by tools/place_by_hand/rivendell_open_walls.json (FEAT.633, 2026-12-26), to replace the legacy elven walls. Whether their walls stand on buildings is part of this ticket's check.

## Cause, second correction (31 Dec, 11:15)

The hand wall_kit line gives the look and makes 105227 count as a building; the LENGTH comes from boundary.local_boundary: a door in an open room answers stone for the whole side. MAPEDIT.1641 (side_frames.wears_the_houses_wall, a front ends with its house) misses rooms that count as a building and houses in a space of their own. 15 such fronts on the whole map, all in Rivendell. Audit: storage/topics/bree-check-1231/rivendell/REPORT.md.

## Worker state 2026-12-31

Branch fix/2463-garden-path-1231 @ 28fba1eee5 pushed, out for review (lead, House Kit New for 3 same-space sides, Reviews). Rule: bake/side_pieces/wall_owners.py. Not baked, not seen in the game. Separate and open: 105212 east, 28 m stepped wall with no house behind it.

## Independent review 2026-12-31 · 28fba1eee5 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 28fba1eee5
- verdict: land
- check: test_wall_owners.py
- source: <storage>/reviews-1230/review-2463-garden-path.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 9a599cea59 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 9a599cea59
- verdict: land
- check: test_wall_owners.py
- source: <storage>/reviews-1230/review-2463-garden-path.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
