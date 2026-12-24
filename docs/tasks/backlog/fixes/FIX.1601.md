---
id: "FIX.1601"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Mapedits"
verification: {"visual": "5765 is a desolated field covered with weeds like 5766"}
topic_plan: "self"
fast_check: "hand layer python tests"
deep_check: "pictures after the bake"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
stage: "in-progress"
branch: "mapedit/after-housekit-1224"
worktree: "mume3d-take-ticket"
stage_note: "Branch joined 2026-12-24 into mapedit/after-housekit-1224; redone on main after House kit lands"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-take-ticket", "branch": "mapedit/after-housekit-1224", "started": "2026-12-24T09:54:32Z"}
---

# FIX.1601 — A room's hand-given materials are lost: floor and state are read from different overlay layers (5765)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A hand-given floor, road or state of a room reaches the bake from one reader; 5765 is a desolated field covered with weeds like 5766.
- No room without a hand value changes.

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

From MAPEDIT.1188 (this one is desolated, a bit of wheat, but mostly grass). road_surfaces.load_materials() and the desolation rule read readings_materials.json only; room_floors also misses layout_hand.json. 5765 has state abandoned in the data and still bakes wheat patches. Wanted: one resolver in the overlay's layer order, its files in the cache keys, a test per reader and layer.

## Views

Capture rooms: 5765, 5766
