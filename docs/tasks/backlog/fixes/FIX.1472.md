---
id: "FIX.1472"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"scenario": "A rubble item whose words name only refuse bakes no stone heap, one naming stone still does", "live": "After a props bake, 103155 The Guardroom shows no stone rubble heaps for its garbage, bones and rags"}
topic_plan: "self"
fast_check: "tests/test_props_bake.py"
deep_check: "the coordinator's props bake"
stage: "in-progress"
branch: "fix/1472-rubble-not-garbage-1224"
worktree: "mume3d-refix-f"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-f", "branch": "fix/1472-rubble-not-garbage-1224", "started": "2026-12-24T18:15:10Z"}
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "6241b36218", "verdict": "land", "check": ["test_props_heap_layer.py", "test_props_bake.py"], "source": "storage/topics/bugfixing-1224b/review-independent-1472.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.1472 — 103155: about twenty stone rubble heaps where the words say garbage, bones and rags
## Goal and scope

Request: 103155: about twenty stone rubble heaps where the words say garbage, bones and rags (ticket title).
Outcome: a heap the reading calls rubble draws as stone only where its words allow stone; refuse draws its bones where named, else nothing.
Depends on: none.
Constraints: bake rules (docs/contracts/bake-rules.md); no new models.

Fact and owner: what a rubble heap is made of, bake/props/decide.py:heap_matter; no registry row, because unchecked_ceiling is full and no drawn check reads it.

## Acceptance

- 103155 The Guardroom draws no stone rubble heaps; its floor shows the bones the words name.
- A rubble item whose words name only refuse draws no stone heap in any room.
- A rubble item whose words name stone still draws rubble.

## Validation

tests/test_props_bake.py Reread.test_rubble_is_stone_and_a_mess_of_refuse_is_not (written, unrun). After a props bake, look at 103155 in the game.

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

Branch fix/1472-rubble-not-garbage-1224 @ 078d8af649, pushed. bake/props/decide.py heap_matter(): a rubble item whose words name refuse and no stone draws bones (where named) or nothing. Unrun: tests (new one in tests/test_props_bake.py), quick_gate, handover_check, bake, screenshots, review. By a read-only count, 38 prop items change (6 to bones), feature rows not counted. No facts row (unchecked_ceiling full). Not covered: heaps of scraps, wood or weapons without a refuse word still draw stone.

## Independent review 2026-12-25 · 078d8af649 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 078d8af649
- verdict: hold
- check: test_props_bake.py
- remaining: facts row for heap_matter with a drawn check
- source: storage/topics/bugfixing-1224b/review-independent-1472.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 6241b36218 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 6241b36218
- verdict: land
- check: test_props_heap_layer.py, test_props_bake.py
- source: storage/topics/bugfixing-1224b/review-independent-1472.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
