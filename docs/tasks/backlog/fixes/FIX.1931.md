---
id: "FIX.1931"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/far_levels_smoke.gd"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_beorn_farm"
deep_check: "tests/far_levels_smoke.gd"
requests: ["FEAT.633"]
---

# FIX.1931 — Beorn farm far models exceed the triangle budget and lose furniture width
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The barn, byre and shed use at most 300 triangles at their far level, with the same authored proportions, roof distinction and doorway.
- The pillar and sleeping platform keep their authored X width and Z depth at reduced detail; the radius used for placement remains half the X width.

## Validation

tests/test_beorn_farm.py, tests/test_beorn_interior.py and far_levels_smoke verify authored triangles and dimensions. Run the Godot smoke at coordinator review after release.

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

## Release follow-up

Board e88658e21af2 on main b067bc51a2: far_levels_smoke fails five times on Beorn farm. Barn/byre/shed far level 768/540/516 tris over 300, pillar and sleeping platform widths. Restore model fidelity within unchanged limits. No landing before release.
