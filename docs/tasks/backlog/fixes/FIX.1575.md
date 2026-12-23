---
id: "FIX.1575"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit"
verification: {"scenario": "After a bake the picture elf-arch.png shows one look from corner to corner"}
topic_plan: "self"
fast_check: "tests/test_side_kits.py"
deep_check: "bake of the side pieces, picture elf-arch.png"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "fix/gatehouse-1574-1223"
worktree: "mume3d-gatehouse-1574"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-gatehouse-1574", "branch": "fix/gatehouse-1574-1223", "started": "2026-12-23T17:07:34Z"}
---

# FIX.1575 — Elven wall beside an arch (13338 south): outer panels plain and flat next to textured ones, a visible seam
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- After a bake the picture elf-arch.png shows one look from corner to corner on the wall with the arch.
- A side open to the sky keeps a window in every bay.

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

## Cause

No texture is missing. The kit elven_house lays its whole bays with wall-plain (flat, windowless plaster) and draws a chance of the windowed panel bay by bay; the half panel beside a way was always wall-half, which has mottled plaster and a lancet window, whatever stood next to it. wall-half was also missing from the kit table's `windows`, so the rule that swaps a windowed panel for the solid one never saw it. Cure: on a side with no front the kit draws one look for the whole side; on a plain side the half beside a way is the plain wall at half its width; wall-half is listed as windowed. The game's own rewrites of a side (joined, painted and untold walls) keep the same rule.
