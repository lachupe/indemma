---
id: "FIX.1209"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "preview_bake step 2p accepts its own preview folder"}
topic_plan: "self"
fast_check: "tests/test_preview_bake.py"
deep_check: "none: preview_bake folder rule"
landed: "25f7d396fdf5 2026-12-20"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer d8983792 (Antigravity subagent)", "day": "2026-12-20", "sha": "25f7d396fd", "verdict": "land", "check": ["test_step_folders.py", "test_preview_bake.py"], "source": "reviewer's own transcript, Antigravity session d8983792 (verdict PASS); it judged the diff of 25f7d396fd, compared line by line on 2026-12-22", "landed": "25f7d396fdf5 2026-12-20", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1209 — preview_bake: step 2p refuses its own preview folder as outside its folder rule
## Goal and scope

Request: the coordinator, 2026-12-17 (reply f3e304153b73): "The preview_bake 2p folder-rule failure is noted as a tool bug; it needs its own ticket and owner." Found by mume-b3 on 2026-12-17 while reproducing FIX.1174's bake1217d red.
Outcome: `tools/preview_bake.sh --steps=edges,sides` runs its steps in the preview folder without step 2p's folder rule refusing files the step wrote inside that same folder. No change to the folder rule's meaning for real bakes.
Depends on: none
Constraints: ADR 0314 (a step's code and files in its own folder); the folder rule stays a hard check: fix how the preview tells the step where its folder is, never a skip.

Fact and owner: the step folder rule, `bake/step_folders.py` (`try`); the preview, `tools/preview_bake.sh`. Check `tools/facts.py who bake/step_folders.py`.

## Acceptance

- On main, `tools/preview_bake.sh --steps=edges,sides` passes step 2p (people) and goes on to the edge and side steps.
- A step that really writes outside its folder is still refused, in a preview and in a bake.

## Validation

Reproduce: on main 21aa0421be (worktree mume3d-1174 at 3e3bfb8624), `tools/preview_bake.sh --steps=edges,sides` ended `VERDICT: FAILED (people (exit 1 ...))`. The step log the preview folder's steps/2p/step.log (storage's scratch, preview-mume3d-1174) says "step 2p broke its folder rule" for every file it wrote, all inside that steps/2p folder (out/people.json, out/people.var, tmp/record.json, step.log, .before.json) and the preview's own logs/people.log. Command run: `env MUME_BAKE_STORE=<preview>/pieces.sqlite python3 -m bake.step_folders try 2p --work=<preview>/steps --map=data/map`.
Checks: a Python test of the folder rule with a work folder outside the repository (the preview's) that accepts the step's own files and refuses one outside.

Named checks: tests/test_step_folders.py and tests/test_preview_bake.py assert that the folder rule accepts the step's own files in a preview work folder outside the repository and refuses a file written outside.

## Decisions and evidence

Likely cause (unchecked): the rule compares written paths against a folder resolved from the repository or the scratch root, not from `--work`, or it counts the preview's log beside the steps. Not investigated further; FIX.1174 was checked on the kept failed run instead.

## Handoff / resume

Updated: 2026-12-17 (UTC)
Commit: none
Implemented: nothing; ticket filed.
Validation: none yet.
Next action: an owner reproduces with the command above and fixes where the folder rule decides the step's folder.
Blockers / unverified: the cause above is a guess.

## Independent review

Reviewer: fresh reviewer d8983792, 2026-12-20. Handed over at 25f7d396fd; the message names no separate SHA for the review. That is the landed commit. Verdict: PASS. Original: status board, message 2056afab3a18, from agy-ca702afd.

## Independent review 2026-12-20 · 25f7d396fd · fresh reviewer d8983792 (Antigravity subagent)

- reviewer: fresh reviewer d8983792 (Antigravity subagent)
- day: 2026-12-20
- sha: 25f7d396fd
- verdict: land
- check: test_step_folders.py, test_preview_bake.py
- source: reviewer's own transcript, Antigravity session d8983792 (verdict PASS); it judged the diff of 25f7d396fd, compared line by line on 2026-12-22
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
