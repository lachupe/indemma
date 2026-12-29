---
id: "FIX.2311"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "Every caller waiting for a refused model is told"}
topic_plan: "self"
fast_check: "a smoke red before"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "2f8689643d72 2026-12-30"
landed_work: "4f63dac24e6a"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "d4efbea5450e", "verdict": "land", "check": ["kit_load_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-169.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "2f8689643d72 2026-12-30"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2311 — A model that cannot be read leaves whoever waits for it waiting for good
## Goal and scope

Request: found 2026-12-29 by the House kit partner (HKP-P3F-2 to P3F-5, storage/topics/house-kit-proofread-1229/findings.md); by reading, mostly not reachable in play today.
Outcome: KitLoad tells every waiting caller when a model is refused, and counts nothing as pending afterwards.
Depends on: none
Constraints: client only, no bake

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- late() and when_in() on a refused path call back with nothing, pending() is 0 (red before).
- P3F-3, P3F-4 and P3F-5 are checked and cured or answered in the ticket.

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

## Decisions and evidence

2026-12-29, from the worker of FIX.2272: ModelMeshes.is_stand_in still reads mesh meta without the GpuReadback lock; take it along here.

## Independent review 2026-12-29 · d4efbea5450e · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: d4efbea5450e
- verdict: land
- check: kit_load_smoke
- source: storage/topics/bugfixing-1224b/review-independent-169.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
