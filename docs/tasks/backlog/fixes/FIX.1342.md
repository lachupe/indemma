---
id: "FIX.1342"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "From 103154 the fortress gate shows one leaf that blocks when shut, opens, and agrees with 103155"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "house_entry_probe.gd --entry=103154:east reports one owner on both faces"
deep_check: "Every front with a gate hangs its measured leaf once. Open arches and gates without a leaf stay as they are"
landed: "2de6016bc81a 2026-12-22"
landed_work: "30683499c716"
implementers: ["91013d92-6920-40ba-89b2-c14c56704d00", "House kit"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["house_door_smoke"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "2de6016bc81a 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1342 — A portal gate standing as its own front never hangs the model's door leaf (Last Bridge fortress 103154 east)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `building_front.gd` hangs the model's measured leaf for a front with a gate the way it does for a house.
- One owner on each face, the same state on both.
- Older than FIX.1327: main fails the same probe lines.

Found with FIX.1327, 2026-12-21: `<storage>/topics/feat-633/review-43/claude-1221/diagnose-1327.md` and `laptop-1327/`.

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

## Note 2026-12-21

Independent review 2026-12-21: LAND (storage topics/feat-633/review-43/claude-1221/review-goal1.md). Waits for the shared bake and its runs.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: house_door_smoke
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
