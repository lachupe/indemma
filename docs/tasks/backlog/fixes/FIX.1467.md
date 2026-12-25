---
id: "FIX.1467"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No flat green sheet on turf hills and no white bar through the Mathom-house 17700"}
topic_plan: "self"
fast_check: "exit_lines_smoke, named_house_lid_smoke"
deep_check: "pictures of 2226 and 17700"
implementers: ["8a4720e5-4b8c-5511-b19f-daf42d23a017", "Graphics"]
landed: "9d70c90d2934 2026-12-24"
landed_work: "9d70c90d2934"
review: {"reviewer": "Exit line reviewer, 2026-12-24", "model": "sonnet", "day": "2026-12-24", "sha": "3bc80cd34c1f", "verdict": "land", "check": ["exit_lines_smoke", "named_house_lid_smoke"], "remaining": "A room wider than about three cells can still be crossed at its far end; cost of the turf picture on a Shire view not measured.", "source": "<storage>/topics/sheet-speckle-1467/review-lines.md, Final look", "topic": {}, "recorded_by": "8a4720e5-4b8c-5511-b19f-daf42d23a017", "landed": "9d70c90d2934 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1467 — A large smooth untextured grey-green sheet stands west of 2226 beside a turf-roofed stone house, and a thin white line runs through a small house north-west of it
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No flat untextured green sheet stands at 2226 or on any turf-roofed hill: roofs, hills and aprons wear the grass picture.
- No bright bar runs through the Mathom-house 17700: a map line is not drawn inside an indoor room it only passes.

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

## Note 2026-12-24

Belongs to Graphics (the user's split of tickets by session, relayed by Bugfixing 2026-12-24, board 1da5c83f9626). Order: after FIX.1538 and FIX.1632.

## Note 2026-12-24

Cause found by reading, 2026-12-24: storage/topics/sheet-speckle-1467/cause.md. FIX.1470: wall pictures imported without mipmaps (286 of 288) though drawn with a mipmap filter; tools/texture_imports.py LOSSY. FIX.1467 sheet: turf hill lids outside build_hillside have a flat colour with no picture; use Smial.turf_material. The white line of FIX.1467 is not settled. No bake for either.

## Note 2026-12-24

Review HOLD (storage/topics/sheet-speckle-1467/review.md): a faded miniature hill turns white; being fixed. White line still open, needs a picture from 1880 looking north.

## Note 2026-12-24

Pictures 2026-12-24 (storage/topics/sheet-speckle-1467/pairs): the flat sheet at 2226 no longer stands, House kit's newer cottage models replaced it; the rule fix covers the hills that still take the old path. The white line is a bright bar inside 17700, along its north wall, wider than the house model; cause being traced. fix/flat-surfaces-1467-1224 @ c86f1fdd09 needs merge/next-bake-1224-housekit on main first (Smial.turf_material), so gate and hand-over follow that landing.

## Note 2026-12-24

The white bar at 17700 was the exit line 2180-2173 drawn through the house between them; fixed on fix/flat-surfaces-1467-1224 @ 616d50286a (the stretch inside an indoor room that is neither end is left out). exit_lines_smoke, far_ways_smoke, architecture_smoke pass on the rented machine; pictures <storage>/topics/sheet-speckle-1467/line-fix.png. Review running. Landing after nb1233.

## Note 2026-12-24

Exit line part reviewed (<storage>/topics/sheet-speckle-1467/review-lines.md), findings answered at fix/flat-surfaces-1467-1224 @ b10f48523a; proving test exit_lines_smoke. Left: merge main after nb1233, landing gate, PLEASE LAND.

## Independent review 2026-12-24 · 3bc80cd34c1f · Exit line reviewer, 2026-12-24

- reviewer: Exit line reviewer, 2026-12-24
- model: sonnet
- day: 2026-12-24
- sha: 3bc80cd34c1f
- verdict: land
- check: exit_lines_smoke, named_house_lid_smoke
- remaining: A room wider than about three cells can still be crossed at its far end; cost of the turf picture on a Shire view not measured.
- source: <storage>/topics/sheet-speckle-1467/review-lines.md, Final look
- recorded_by: 8a4720e5-4b8c-5511-b19f-daf42d23a017

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
