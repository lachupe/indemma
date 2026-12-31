---
id: "FIX.2447"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "A window closed before its model arrives leaves no script error"}
topic_plan: "self"
fast_check: "kit_load_smoke"
deep_check: "landing gate"
landed: "c6f6974a5cec 2026-12-31"
landed_work: "ce0862e640fb"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "96c9af9449", "verdict": "land", "check": ["kit_load_smoke"], "source": "<storage>/topics/bugfixing-1230/review-325.md", "landed": "c6f6974a5cec 2026-12-31", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
closed: "2026-12-31"
---

# FIX.2447 — A model that arrives after its window closed prints a script error
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A window closed before its model arrives leaves no script error, and the late model is given to nobody.
- A window still open gets its model in place of the stand-in.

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

## Found 2026-12-30

In a run with real drawing (inventory_actions and equipment_doll smokes, origin/main dd87acf460): SCRIPT ERROR "Invalid type in function _swap_in: the Object-derived class of argument 2 (previously freed) is not a subclass of the expected argument class", from src/runtime/render/kit_load.gd _deliver. KitLoad.instance() binds the stand-in node into the late call; when its owner is freed before the model arrives, the typed parameter `standing: Node` refuses the freed object before the is_instance_valid check in the body can run. The player sees nothing, an error stands in the log; a headless smoke never loads late, so no test holds it. Root: a late call should not hold a node that may be gone (keep its instance id and look it up). The same class: other callables bound with nodes for KitLoad.late; check them all, `into()` captures its target in a lambda. Needs a test that frees the node before delivery.

## Independent review 2026-12-30 · c6f6974a5cec · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-30
- sha: c6f6974a5cec
- verdict: land
- check: kit_load_smoke
- source: <storage>/topics/bugfixing-1230/review-317.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 96c9af9449 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 96c9af9449
- verdict: land
- check: kit_load_smoke
- source: <storage>/topics/bugfixing-1230/review-325.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
