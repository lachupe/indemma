---
id: "FIX.1598"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Mapedits"
verification: {"visual": "the way in stands on the pond bed under the surface at 3166 east"}
topic_plan: "self"
fast_check: "cave_mouths_smoke"
deep_check: "pictures after the bake"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
stage: "in-progress"
branch: "claude/me-1598-pond-59ea94"
worktree: "mume3d-take-ticket"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-take-ticket", "branch": "claude/me-1598-pond-59ea94", "started": "2026-12-23T23:02:15Z"}
---

# FIX.1598 — A way in from an underwater room stands on the pond's surface instead of under it (3166 east)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A way in that leaves an underwater room stands on the pond's bed, under the surface (3166 east, 3157 north, 18161 north, 14674 east).
- No way in from a dry room moves.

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

## Scope

From MAPEDIT.319 (Door of Inside a Pond stands far from its water). An underwater room's floor is its water surface (3166: floor 8.92 = pond level 8.92, bed 7.3), so the mouth of space:underwater-cavern stands on the surface though both room texts put it under water. Wanted: the portal of an underwater room has its top under the level. Read in the data of 2026-12-23, not seen drawn.

## Views

Capture rooms: 3166, 3157, 18161, 14674
