---
id: "FIX.1469"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"visual": "Stone wall tops and courses at 5616, 119746 and 103155 show straight unbroken edges, no comb-like teeth"}
topic_plan: "self"
fast_check: "covering test of the changed wall code, once runs reopen"
deep_check: "look in the game at 5616, 119746, 103155"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
stage: "in-progress"
branch: "fix/1469-torn-wall-edges-1224"
worktree: "mume3d-refix-d"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-d", "branch": "fix/1469-torn-wall-edges-1224", "started": "2026-12-24T18:11:16Z"}
---

# FIX.1469 — Comb-like torn edges on stone wall tops and courses (5616, 119746, 103155)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Stone wall tops and courses at 5616, 119746 and 103155 show straight unbroken edges, no comb-like teeth.
- Walls elsewhere keep their height, openings and materials.

## Validation

Capture rooms: 5616, 119746, 103155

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

## Note 2026-12-24

Cause: the mannish wall, wall-half and wall-buttress models held plinth and coping as about 130 loose stones with open joints (comb teeth at top, mid-height, foot). Change: tools/meshy/solid_bands.py rebuilds them as unbroken bands; wallkits pack published (store c4796f4a); branch fix/1469-torn-wall-edges-1224 @ 0234602299. Not handed over: unrun are covering tests, gate, Godot import, in-game look and screenshots. Still to do when Godot is open: regenerate data/render/model_stand_ins.json (tools/model_stand_ins.gd; its test fails until then), rebuild the Low texture variants of the three models (tools/meshy/texture_variants.py; Low still shows the comb), world manifest hashes follow at the next bake.

## Decisions and evidence

28 Dec, Bugfixing: seen in 0.5.1 inside the Mayor's Office 2217 and 110143 too (2208-sheet.png). The repair of 24 Dec (0234602299) was never handed over and its worktree is gone; House kit asked whether it touches these models, else Bugfixing takes it over.
