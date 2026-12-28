---
id: "FIX.2226"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
closed: "2026-12-28"
superseded_by: "FIX.2147"
---

# FIX.2226 — The floor hole over a covered way down is cut before the player finds it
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

## Cause

Read from the code, not yet seen running: src/shared/rooms/room_floor.gd:57-72 and :309-330 and stair_hole at src/runtime/rooms/room_exits.gd:651 cut the floor opening without asking whether the way is concealed, while the stairs, models and lamp over it are left out. At most 77 indoor rooms; which of them really cut a hole needs the engine. Fix: ask the same concealment the way pieces ask, and cut when the way is found; about 10 to 20 lines and a smoke test. Findings: storage/topics/house-kit-1228/HIDDEN-ENTRANCES.md.

## Superseded 2026-12-28 by FIX.2147

same fault, already cured by FIX.2147: fix/2147-hidden-floor-hole-1228 @ 953a1245cf, review LAND, waits for the bake in fix/bugfixing-joint-1228b; covers down_hole_anchor and stair_hole
