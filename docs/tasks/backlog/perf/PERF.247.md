---
id: "PERF.247"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "A deliberately wrong neighbour rule in Python makes the package check fail; the real map gives 0 different sides"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "tests/test_baked_layout_pieces.py"
deep_check: "tools/beside_probe.gd on the newly baked world, run by the package checks"
---

# PERF.247 — Check the baked room neighbours against the game's own geometry on every package
## Goal and scope

From the independent review of PERF.232 (ordered room neighbours) at d399e77698, 2026-12-26. The packed game reads neighbours
computed by `beside` in `bake/layout_py/map_layout.py`. Edited and text-read maps use `MapLayout.beside` in
`src/shared/map/map_layout.gd`. If the two rules drift, the game changes and no test fails: `baked_layout_smoke` takes its lists
from GDScript (`tools/lib/baked_fixture.gd`), and only the hand-run `tools/beside_probe.gd` compares both on the real map.
Depends on PERF.232 being landed and baked.

## Acceptance

- Every package compares the baked neighbours with the game's geometry on the new world, in order, and refuses a difference.
- A deliberately wrong neighbour rule in Python makes that check fail.
- The `layout.placement` row of `docs/contracts/facts.json` names the neighbour lists.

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
