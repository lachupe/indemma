---
id: "FEAT.920"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.920 — One rock surface for the whole cave system: squarish but irregular cut faces
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Note 2026-12-30

The user, 2026-12-30 (to the dwarven architect): 'This is nit only about hewn walls. Goal of the house kit was to replace city kit. All types of it. Cave system is supposed to replace caves, caverns and similar.' 'We need the same surface for the cave system. Swuarish, but still irregular. With walls, but may be big or smaller.' Outcome: the rock of the cave shell itself carries a relief of squarish, irregular blocks and faces, large and small, in one continuous surface: no panels, no repeated width, no evenly spaced ledges (today a shelf every 1.9 m, bake/cave_shell/mesh.py SHELF_HEIGHT, reads as stacked slabs). Source of the look: tools/house_lab/hewn_parts.py cleft() and the hewn wall of dwarven_parts.py. First pictures: a small cut passage and a big cavern. Branch feat/cave-cut-surface-1230, worktree mume3d-hk-cavecut. Goes with a planned bake.
