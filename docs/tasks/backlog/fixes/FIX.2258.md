---
id: "FIX.2258"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The rooms' pictures after the next bake"}
topic_plan: "self"
fast_check: "tests/test_side_kits.py"
deep_check: "landing gate"
landed: "bfc1280a2243 2026-12-31"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes", "Mapedit and small map fixes"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "7905a77fa8", "verdict": "land", "check": ["test_side_kits.py"], "source": "<storage>/topics/bugfixing-1230/review-357.md", "landed": "bfc1280a2243 2026-12-31", "held_by": ["Reviews (Antigravity)"], "answers": "Closing review 357 LAND/CLOSE on main 7905a77fa8 for room 580 notch cure (7d18687df9 / without_notches in building_fronts.py); room 2016 black pit is split to open ticket FIX.2398 and noted on FIX.2258.", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
closed: "2026-12-31"
---

# FIX.2258 — Dark four-cornered patches on the rock slope beside room 580, and a black pit beside 2016
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The cause of the dark four-cornered patches beside room 580 and of the black pit beside 2016 is named, with the step or code that makes it.
- Neither shows in a picture from the same cameras after the cure; the same fault is counted over the whole map.

## Validation

Capture rooms: 580 2016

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

## Seen 2026-12-29

On main's nb10 world: standing in room 580 and looking south, dark hard-edged four-cornered patches lie on the striped rock slope right of the house (also from above, left of the house). From above room 2016 a black pit with straight edges shows beside the mossy mound to the east. Pictures storage/topics/house-kit-1228/shepherdess.png, shepherdess-play.png, hollow-tree-play.png. Cause not looked for.

## Note 2026-12-30

2026-12-30: split. The 580 half (dark notch in the slope) is cured on fix/2240-2258-stairs-patches-1230; the 2016 half is now FIX.2398.

## Independent review 2026-12-31 · 7905a77fa8 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 7905a77fa8
- verdict: hold
- check: test_side_kits.py
- source: <storage>/topics/bugfixing-1230/review-357.md
- holders: Reviews (Antigravity)
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2026-12-31

The title held two faults; the black pit beside 2016 is its own ticket since 2026-12-30, FIX.2398, open there. What is left here is room 580 alone, and that has landed.

## Independent review 2026-12-31 · 7905a77fa8 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 7905a77fa8
- verdict: land
- check: test_side_kits.py
- source: <storage>/topics/bugfixing-1230/review-357.md
- held_by: Reviews (Antigravity)
- answers: Closing review 357 LAND/CLOSE on main 7905a77fa8 for room 580 notch cure (7d18687df9 / without_notches in building_fronts.py); room 2016 black pit is split to open ticket FIX.2398 and noted on FIX.2258.
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
