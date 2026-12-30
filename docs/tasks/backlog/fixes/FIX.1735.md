---
id: "FIX.1735"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"visual": "17501 south: the mouth stands up the cliff, not on the ground"}
topic_plan: "self"
fast_check: "the made-up case and the whole-map check"
deep_check: "picture after the bake"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "3670b4f90062", "verdict": "land", "check": ["test_wayin_drawn.py"], "remaining": "17501 itself: the room up the cliff is not cured", "source": "storage/topics/bugfixing-1224b/review-independent-1735.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.1735 — The mouth of the ventilation shaft (17501 south) is drawn on the ground, the words place it up the cliff
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 17501 south: the mouth stands up the cliff where the words place it.
- A climb that gets no mouth names its reason in the bake.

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

Found with FIX.1304 slice 2, by reading. The way is an open one (a silent climb); mouths_of() takes portals only, so the bake never tries a mouth there and gives no reason. FIX.1304 seats the knob for now. Source: storage/topics/bugfixing-1224b/1304c-findings.md.

## Capture

Capture rooms: 17501

## Corrected 2026-12-25

The ticket's premise was wrong (filed by Bugfixing). 17501: "The ventilation shaft ends in a cave, facing north. The caveentrance is located approximately seven yards up a sheer cliff face." The cave up the cliff is room 17501 itself; its south exit is the shaft going inward at the room's own level, its way down (17394) is the drop. Right would be: 17501 as a small cave open to the north, a rock face of about seven yards below its north edge, the drop over that edge and not a hole in the floor. That is an edit of one place (four rooms stand so: 17501 60808 119695 119696), not a mouth rule; not started, the user said hold. Done on fix/1735-shaft-mouth-1225 @ 3670b4f900: the bake names why a cave way got no mouth (4 ways: 17501 south, 3130 east, 9559 south, 104781 north); unreviewed, its test unrun. Findings: storage/topics/bugfixing-1224b/1735-findings.md

## Independent review 2026-12-25 · 3670b4f90062 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 3670b4f90062
- verdict: land
- check: test_wayin_drawn.py
- remaining: 17501 itself: the room up the cliff is not cured
- source: storage/topics/bugfixing-1224b/review-independent-1735.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decision 2026-12-30 (the user)

Asked: 'Should I rebuild those four caves up the cliff for the next bake?' (1 rebuild all four as the text says, 2 keep holding). The user: '1'. The hold of 25 Dec is lifted. Wanted: 17501, 60808, 119695 and 119696 each a small cave open to the north, about seven yards of rock face below its edge, the way down over that edge and not a hole in the floor. Next bake; pictures to the user afterwards.

## Correction to the decision, 2026-12-30

The question to the user described all four rooms by 17501's text; that was wrong for three. Read from data/map: only 17501 is a cave facing north about seven yards up a sheer face (down to 17394). 60808 (from 60181, exit west) is a narrow, icy cleft high on the WESTERN side, a slide of about five meters. 119695 (down to 13539) and 119696 (down to 13538) are narrow, icy clefts high on the NORTHERN side, falls of about five and eight meters. The user chose 'rebuild all four as the text says', so each is built by its own text: a cleft in ice, not a cave, for the three. The user is told of the correction in the same chat. No floor hole was shown for these three; only 17501's is proven. All three are death traps: nothing about that goes into public text beyond the room words.
