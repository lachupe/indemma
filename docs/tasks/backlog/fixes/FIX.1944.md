---
id: "FIX.1944"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "props_smoke passes with the FEAT.794 crowns in the pack"}
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "props_smoke"
---

# FIX.1944 — The props test demands one surface of a tree, and the new crowns have two: every landing gate that runs it is red
## Goal and scope

FEAT.794 draws 18 trees with two surfaces, wood and leaf cards. `tests/props_smoke.gd` still asked every tree of the kit trial for one, so seven checks (trees_1119_*) were red in every gate that ran it, also on branches that touch no tree.

## Acceptance

- `props_smoke` passes with the FEAT.794 crowns in the pack.
- A tree without the crown mark must still have exactly one surface.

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
