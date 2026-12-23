---
id: "FIX.1168"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-9f"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "7fe4c002ff36", "verdict": "land", "check": ["test_package_status.py"], "source": "<storage>/topics/bugfixing-1223/review-tools.md; review started by the Bugfixing session, which led the DeepSeek builder", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "DeepSeek worker bf-ds-tools", "mume-9f"]
stage: "handed-over"
branch: "fix/bugfixing-batch-1223@f67f6b50748118240a0ccfbe47d10bab1fc2d60c"
worktree: "mume3d-bf-tools"
stage_note: "In the batch fix/bugfixing-batch-1223; reviewed LAND; gate passed 2026-12-23 (15 smokes, 26 Python modules)."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-tools", "branch": "fix/bugfixing-batch-1223@f67f6b50748118240a0ccfbe47d10bab1fc2d60c", "started": "2026-12-23T19:38:58Z"}
---

# FIX.1168 — Package status counts the tied ticket feed as an interrupted second attempt

## Goal and scope

The coordinator observed this on 2026-12-15 after props1215a. The Fast loop goal requires a failed landing
to resume at its failed step. A successful landing must never suggest another run because it updated tied tickets.

Check how `tools/package_status.py` groups operations after LANDED. Preserve the single package record
under ADR 0323. The tool reads `machine.package_live` from `tools/godot_slot.sh`.

## Acceptance

- A successful package with a tied ticket feed reports one landed attempt and offers no resume.
- Report a failure to land feed records separately so the coordinator can recover those records alone.
- Recognize actual reruns, explicit resumes and interrupted attempts, including a new attempt after a landing.

## Validation

Exercise the cases above in `tests/test_package_status.py` using synthetic package records.
Check the result against `python3 tools/package_status.py props1215a` while the records are available.

## Decisions and evidence

Both jobs returned zero. The package landed at c808784a56 and the feed at 0238aa04b3.
The status command reported a second interrupted attempt and recommended resuming the package.
The attempt parser starts a new attempt at the first feed step after LANDED.

## Reconciled 2026-12-18 (Stabilize)

Not started: the user's stop on new tickets 2026-12-18 ("finish the tickets you work on and do not start any new"). Status open, no stage, owner unassigned.

## Independent review 2026-12-23 · 7fe4c002ff36 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 7fe4c002ff36
- verdict: land
- check: test_package_status.py
- source: <storage>/topics/bugfixing-1223/review-tools.md; review started by the Bugfixing session, which led the DeepSeek builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
