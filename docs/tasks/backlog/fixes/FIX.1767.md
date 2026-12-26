---
id: "FIX.1767"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "instance_cache_smoke passes with the objects left at exit back near 19"}
topic_plan: "self"
fast_check: "a smoke that frees a session's readers and sees them gone"
deep_check: "instance_cache_smoke"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "f7f3b51ea64d", "verdict": "land", "check": ["pk_switch_smoke", "instance_cache_smoke"], "remaining": "the joint branch's landing gate", "source": "storage/topics/bugfixing-1224b/review-independent-1767.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1225i@9d3116e874"
worktree: "mume3d-bf-808"
stage_note: "In the joint branch; with Bake maintenance for landing and bake"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-808", "branch": "fix/bugfixing-joint-1225i@9d3116e874", "started": "2026-12-26T04:33:20Z"}
---

# FIX.1767 — The PK switch and its callbacks hold each other alive, so the session's readers leak at exit
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No reference cycle through PkSwitch.features: the readers, the rescue offers and the switch are freed when the session ends.
- A test is red before the cure and green after it.
- instance_cache_smoke leaves about as many objects as before main 4b0e4589f3 (19), with no limit raised.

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

## Evidence, 26 Dec 2026

instance_cache_smoke leaves 19 ObjectDB instances on the joint branch with main ca7a9daceb, 50 (the limit) and 15 resources on main d8e79d7a0e, 52 on fix/bugfixing-joint-1225g @ 2b98dfcd42 (red). Rented runs 024741, 031625, 032029 of 26 Dec. By reading, not proven by a test: text_dialogs.gd registers a lambda that captures readers in readers.pk_switch.features, so readers -> pk_switch -> features -> lambda -> readers; rescue_offers.gd registers a lambda that captures itself in the switch it holds. Both came with FEAT.490 (b7231942f2).

## Validation

pk_switch_smoke (red at de4853aa87, green at f7f3b51ea6) and instance_cache_smoke (52 objects left before, 19 after; limit 50 unchanged), rented machine, 2026-12-26.

## Independent review 2026-12-26 · f7f3b51ea64d · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: f7f3b51ea64d
- verdict: land
- check: pk_switch_smoke, instance_cache_smoke
- remaining: the joint branch's landing gate
- source: storage/topics/bugfixing-1224b/review-independent-1767.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
