---
id: "FIX.2344"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "Tall climbs face their cliff all the way"}
topic_plan: "self"
fast_check: "a smoke red before"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "5925a4f5e984 2026-12-30"
landed_work: "4f63dac24e6a"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "0e0866752eea", "verdict": "land", "check": ["way_builder_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-167.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "5925a4f5e984 2026-12-30"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2344 — Holds, ropes and cracks of tall climbs turn away from the cliff in their middle part
## Goal and scope

Request: found 2026-12-29 by the House kit partner by reading (HKP-P4H-1 and HKP-P4H-2, storage/topics/house-kit-proofread-1229/findings.md); not reported by a player.
Outcome: every stage of a climb faces the same cliff. ground_way_builder.gd takes the direction from each stage's own lean and falls back to north for an upright stage; the finder counts 10 stages in 9 climbs over 12 m, and 26 climbs of several faces drawn double.
Depends on: none
Constraints: client only, no bake

## Acceptance

- The upright middle stages face as their neighbours or the way's own normal say.
- No face of a climb is drawn twice.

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

## Independent review 2026-12-29 · 0e0866752eea · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 0e0866752eea
- verdict: land
- check: way_builder_smoke
- source: storage/topics/bugfixing-1224b/review-independent-167.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
