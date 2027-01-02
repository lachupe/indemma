---
id: "FIX.2579"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_launcher_export passes"}
topic_plan: "self"
fast_check: "tests/test_launcher_export.py"
deep_check: "launcher_run_smoke in the FEAT.950 run"
stage: "baking"
stage_note: "package nobake0102d"
---

# FIX.2579 — The launcher's export does not list machine_memory.gd, which start_pick.gd names since FIX.2518: the next release's launcher may not start
## Goal and scope

Request: found 2027-01-02 while building FEAT.950: `python3 -m unittest tests.test_launcher_export` fails on main with
"scripts the launcher names but its export does not list": src/runtime/core/machine_memory.gd, named in
src/runtime/render/start_pick.gd since FIX.2518 (75bd90e82e, landed 2027-01-02). No release tag holds that commit yet.
Outcome: the Launcher preset in export_presets.cfg lists machine_memory.gd, so launcher.pck holds every script it names.
Depends on: none
Constraints: the launcher is its own export (tools/release/packs.json, pack `launcher`).

Fact and owner: none

## Acceptance

- tests/test_launcher_export.py passes; the fix rides on feat/delta-files-950, which edits the same line of the preset.

## Validation

tests/test_launcher_export.py; tests/launcher_run_smoke.gd in the FEAT.950 run.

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
