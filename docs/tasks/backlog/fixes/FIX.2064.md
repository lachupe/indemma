---
id: "FIX.2064"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the acceptance lines hold in a picture of 105229"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "Bugfixing", "House kit Rivendell", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "e972a80287d0 2026-12-29"
landed_work: "f4a70705efa7"
review: {"reviewer": "fallsfirst and fallshigh", "model": "Codex", "day": "2026-12-29", "sha": "b8874723946f", "verdict": "land", "check": ["bridge_arch_smoke"], "remaining": "Check hedge rails and landing harp after bake.", "source": "storage/topics/rv-outdoor-28/fallshigh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "e972a80287d0 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2064 — Bridge 105229: its words name dense green hedges along both sides of the path in place of banisters; the bridge shows none
## Goal and scope

Request: found by the review of FIX.1700 (storage/topics/bugfixing-1224b/review-independent-74.md); part of the bridge model, not of a room side.
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The bridge at 105229 has hedges along both sides of its path where its words put them ("dense, green hedges which grow on both sides of the pathway"), and no banister there.
- Other bridges whose words name hedges or plants as their rail are counted; one rule covers them.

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

## Independent review 2026-12-29 · b8874723946f · fallsfirst and fallshigh

- reviewer: fallsfirst and fallshigh
- model: Codex
- day: 2026-12-29
- sha: b8874723946f
- verdict: land
- check: bridge_arch_smoke
- remaining: Check hedge rails and landing harp after bake.
- source: storage/topics/rv-outdoor-28/fallshigh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
