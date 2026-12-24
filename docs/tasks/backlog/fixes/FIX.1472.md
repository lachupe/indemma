---
id: "FIX.1472"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A rubble item whose words name only refuse bakes no stone heap, one naming stone still does", "live": "After a props bake, 103155 The Guardroom shows no stone rubble heaps for its garbage, bones and rags"}
topic_plan: "self"
fast_check: "tests/test_props_bake.py"
deep_check: "the coordinator's props bake"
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
