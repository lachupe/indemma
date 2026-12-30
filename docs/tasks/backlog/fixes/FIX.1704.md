---
id: "FIX.1704"
kind: "fix"
status: "parked"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "8af3bebc30cf", "verdict": "land", "check": ["house_parts_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-174.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.1704 — Headless: material_get_instance_shader_parameters gets a null material (warm_kinds_census, house_parts_smoke, reach_preload_smoke)
## Goal and scope

Outcome: no headless run prints 'Parameter "material" is null' any more, with its cause named.

## Acceptance

- warm_kinds_census, house_parts_smoke and reach_preload_smoke run without the line.

## Validation

house_parts_smoke, reach_preload_smoke.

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

## Finding 2026-12-25

Found by the independent review of FIX.1497, not asked for by the user. Headless runs print the engine error once: warm_kinds_census.gd:186, house_parts_smoke.gd:263, and reach_preload_smoke.gd:571 at fresh.free(). It fails nothing. Root cause not found; older than FIX.1497.

## Cause found 2026-12-25 (Bugfixing)

Four probe runs with a Logger counter: the headless dummy renderer prints the line once per surface when a MeshInstance3D that was in the tree is freed, its mesh living on (a shared cached model) and its override materials dying with it. Not printed when the overrides are cleared first, the mesh is unique or the materials live on. That the dummy renderer does not tell the instance is inferred, not read in engine source; the real renderer was not run. Only headless runs meet it; nothing fails. A cure here would mean clearing overrides before every free, so nothing was changed. Parked; reopen if the line ever shows in a player's log. Findings: <storage>/topics/bugfixing-1224b/1704-findings.md

## Independent review 2026-12-30 · 8af3bebc30cf · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 8af3bebc30cf
- verdict: land
- check: house_parts_smoke
- source: storage/topics/bugfixing-1224b/review-independent-174.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
