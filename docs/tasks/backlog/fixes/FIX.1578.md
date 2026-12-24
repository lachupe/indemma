---
id: "FIX.1578"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The dry run on the committed map of moved paths exits 0"}
topic_plan: "self"
fast_check: "test_move_paths.py"
deep_check: "tools/quick_gate.sh --landing"
landed: "408d875c8414 2026-12-24"
landed_work: "914a8cad9430"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "DeepSeek worker of the Bugfixing session", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "bd5239482593", "verdict": "land", "check": ["test_move_paths.py"], "source": "<storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session", "landed": "408d875c8414 2026-12-24", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-24"
---

# FIX.1578 — move_paths.py --dry-run stops on the real map: 175 old entries name files that no longer exist
## Goal and scope

Request: none; found 2026-12-23 in the review of FIX.1143.
Outcome: `tools/move_paths.py --dry-run` runs through on the real map of moved paths: an entry whose file is gone is reported, not a stop. A real move still refuses a missing source.
Depends on: none
Constraints: none beyond AGENTS.md

Fact and owner: none (tool)

## Acceptance

- The dry run on the committed tools/moved_paths.json exits 0 and lists what it would skip.
- A real move whose source is missing is refused as before.

## Validation

- `test_move_paths.py`.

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

## Independent review 2026-12-23 · f80a6d1f1d10 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: f80a6d1f1d10
- verdict: land
- check: test_move_paths.py
- source: <storage>/topics/bugfixing-1223/review-small2.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · bd5239482593 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: bd5239482593
- verdict: land
- check: test_move_paths.py
- source: <storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
