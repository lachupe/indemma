---
id: "FIX.1482"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_rehearsal.py: two sessions' kept folders both stay, also after a red run; a checkout without a model ends with exit 3 and names it"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_rehearsal"
deep_check: "tools/preflight.sh in a checkout without its models says not run"
landed: "7b5b5bfcce8b 2026-12-24"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "a DeepSeek and a Sonnet worker led by the Bugfixing session", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "0786aa6219ee", "verdict": "land", "check": ["test_rehearsal.py"], "source": "<storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session", "landed": "7b5b5bfcce8b 2026-12-24", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-24"
---

# FIX.1482 — A kept or failed rehearsal deletes the folder another session kept, and a checkout without its models reads as a failed bake step
## Goal and scope

Request: the user, 2026-12-21: "Review all tests in the project ... Optimize, retire, find uncovered places (check bugreports from before)". Left open by that review; on 2026-12-22 the user asked for the Tests session "only wrap up and land", so nothing here is built yet.
Outcome: two faults of `tools/rehearsal.py` are gone. (1) A rehearsal never removes a folder another session kept. (2) A checkout that lacks models a step opens ends "not run" (exit 3) and names them, not "a step failed" (exit 1).
Depends on: FEAT.708 on main (13:00 package of 2026-12-22).
Constraints: ADR 0140 (the rehearsal writes only its scratch folder); the disk of the test machine is about 90 % full and one folder is up to 1 GB, so kept folders may not pile up without a limit either.

Fact and owner: none

## Acceptance

- Two rehearsals in one `--out` folder, each kept, by two sessions: both folders are there afterwards. The same when the second one fails or differs without `--keep`.
- A session's own older kept folder still goes when it keeps a newer one, and folders of killed runs are still swept.
- In a checkout without one of the models a step opens, `python3 tools/rehearsal.py` ends with exit 3 before the first step and names the missing files.
- `tools/preflight.sh` shows that as not run, not as a red.

## Validation

`tests/test_rehearsal.py`: two kept folders with different owners; a made-up checkout with one model taken away.

## Decisions and evidence

Read in the code at 76264ed361 (`tools/rehearsal.py`), 2026-12-22:
- `keep(folder)` removes every other folder in the same root whose owner.json says `kept`. The root is `<storage>/rehearsal` by default, one for the whole machine. owner.json of a kept folder is `{"kept": true}`: the maker's name is gone, so nobody can tell whose it is.
- `whole()` calls `keep()` with `--keep`, and also after every FAILED or DIFFERS. So a red preflight of one package deletes the folder another session kept to study.
- `refused()` looks only at bwrap. The made-up checkout links to the `assets/` of the checkout it was made from, and models there are git-ignored (seen missing in a fresh worktree: `assets/wallkits/dwarven/wall.glb`). Which steps open which models is not listed yet: that is the first thing to find out, from the steps' own records of what they read.
Proposal, not decided: write the session or worktree into owner.json and remove only one's own older folder, with a limit in number or size for all.
Until then: keep with an `--out=DIR` of your own, or copy the folder away. The warning stands on the status board (2026-12-22).

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: nothing
Validation: none
Next action: refine and fix once FEAT.708 is on main
Blockers / unverified: the list of models the steps open

## Independent review 2026-12-23 · 0afcb2c20dc6 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 0afcb2c20dc6
- verdict: land
- check: test_rehearsal.py
- source: <storage>/topics/bugfixing-1223/review-tools3.md; review started by the Bugfixing session, which led the builders
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · 0786aa6219ee · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: 0786aa6219ee
- verdict: land
- check: test_rehearsal.py
- source: <storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
