---
id: "FIX.1734"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "96294 north: a built stone doorway stands there, not a cave mouth"}
topic_plan: "self"
fast_check: "the made-up case and the whole-map check"
deep_check: "picture after the bake"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "57018b20d81e 2026-12-28"
track: "House kit track"
---

# FIX.1734 — A doorway in a granite building is drawn as a cave mouth of rock (96294 Top of a Small Hill, north)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 96294 north shows a built stone doorway, not a cave mouth.
- No way whose words tell of a building is drawn with a rock mouth, counted on the whole map.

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

## Origin, 2026-12-25

Found with FIX.1304 slice 2, by reading. The room's words tell of a wide opening in a granite building; portal_look.mouth_of() lets a way set into a building fall through to the outcrop mouth. Other rooms of this kind are not counted yet. Same family as FIX.1730 (an entrance front of the wrong kind): start after its findings. Source: storage/topics/bugfixing-1224b/1304c-findings.md.

## Capture

Capture rooms: 96294

## Findings 2026-12-25

96294: the building's two hidden cellars counted as underground rooms, so the place became a cave (tools/found_gd/layout/space_rules.gd kind_of). Cured on fix/1734-granite-doorway-1225; a stone arch for ways read as an opening of stone set into a building follows there. Not cured, other cause (nothing asks the reading of the single way): 118841 east, 12917 west, 13420 north, 7325 south lead from a built place through a rock mouth. Findings: storage/topics/bugfixing-1224b/1734-findings.md

## Decided 2026-12-25 (Bugfixing)

No arch: ADR 0427, the user: "Never put a single archway anywhere. Never". Only the root is cured (fix/1734-granite-doorway-1225 @ 12fed6c249): 96294 and seer-s-lodging (117686) are houses again, no caves; musty-root-cellar's kind becomes shaft, its look stays. After the bake 96294 gets the ordinary house front, not yet granite: there is no Mannish stone doorway in a wall without a door among the models. Two ways want one: 96294 north and 119060 west. A model to order, a question of look; held.

## Independent review 2026-12-25 · 12fed6c24907 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 12fed6c24907
- verdict: land
- check: found_family_smoke
- remaining: gate at the join; a stone doorway model is missing
- source: storage/topics/bugfixing-1224b/review-independent-1734.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Seen in the new world

2026-12-26, world of nb1226, 96294 north, pictures storage/rented/results/tmp-bf-nobake-on-main-1226-1226-165913-934763/pics/w96294o.png w96294s.png. The cave mouth is gone, a house stands there. But it is a log hut with a thatched roof, while the words say 'a small stone building' of 'grey granite blocks'. Before a new model is asked for: look for a small stone house among the models there are, with a doorway to the south, and find out why the house rule does not read the stone.

## Verification 2026-12-28: failed

The landing 6bd69ee95379 names it in a `Fixes:` trailer, but its rooms (96294) printed the same before and after the package (tools/room_changes.py show FIX.1734): an unchanged room cannot pass, so it is open again.

## House kit check 2026-12-30

Stays open: 96294 north still wears the log cabin houses_small_cabin in tonight's world.
