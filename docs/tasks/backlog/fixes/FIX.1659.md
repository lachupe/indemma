---
id: "FIX.1659"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit"
verification: {"scenario": "The path runs through the middle of the opening from both sides"}
topic_plan: "self"
fast_check: "room_materials_smoke"
deep_check: "room_materials_smoke and side_draw_smoke on the baked world"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/rivendell-homes-1444-1223"
worktree: "mume3d-homes-1444"
stage_note: "Starts after nb1233 lands"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-homes-1444", "branch": "feat/rivendell-homes-1444-1223", "started": "2026-12-24T14:23:29Z"}
---

# FIX.1659 — Fornost alley (rooms 3894/3918): the doorway opening misses the path, which runs beside it
## Goal and scope

Request: the user, 2026-12-24: 'Create a ticket, assign to house kit session. Continue to landing.' Found by package nb1233's after-bake tests.
Outcome: in Fornost's narrow alley the doorway opening between 3894 and 3918 stands where the path runs. Other openings stay.
Depends on: package nb1233 landing
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In 3894 and 3918 the path runs through the middle of the doorway opening, seen from both sides.
- room_materials_smoke passes with the passage's name taken out of its known list, its limit unchanged.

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

## Note 2026-12-24

The user, 2026-12-24: 'Create a ticket, assign to house kit session. Continue to landing.' Found by the after-bake tests of package nb1233: tests/room_materials_smoke.gd counts doorway openings that miss their path. Passage 3894/3918 (a narrow alley in Fornost) is one; the path runs beside the opening. The test names it as a known passage until this is fixed; remove the name with the fix. Route: House kit session.
