---
id: "FIX.1208"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"test": "The found tool's deck_pair() and lean() give the bake's answers from one owner or a parity fixture"}
topic_plan: "self"
fast_check: "test_bridge_one_owner.py"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "43b416a112e8", "verdict": "land", "check": ["test_bridge_one_owner.py"], "source": "<storage>/topics/bugfixing-1223/review-1208.md; the reviewer judged cf169af69b; since then only merges of main (two conflicts, read by the Bugfixing session, not by the reviewer) and the parity test's stand-in world", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Sonnet worker of the Bugfixing session", "mume-9f"]
stage: "handed-over"
branch: "fix/1208-deck-pair-lean-1223@43b416a112e8cf5e1150473a7121288d26fa5dd5"
worktree: "mume3d-bf-1208"
stage_note: "Gate PASSED on the tip on the rented machine (gate-1208.log); reviewed LAND at cf169af69b, later only merges of main and the parity test. handover_check refuses only for the old Godot import on arch, not imported there on purpose. No bake."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1208", "branch": "fix/1208-deck-pair-lean-1223@43b416a112e8cf5e1150473a7121288d26fa5dd5", "started": "2026-12-24T18:05:42Z"}
---

# FIX.1208 — The found tool's GDScript way rules keep their own bridge-only deck_pair() and lean(), apart from the bake's deck_of()
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The found tool's deck_of() and lean() give the bake's rule answer (way, branch, support, and spot before the cave shell's seat()) for every deck ladder, free climb and supported way on the shipped map, counted, within 0.01. Left out and listed: open deathtrap ends (FIX.1249) and what later bake steps change (the shell's seat() and floor_rises(); FIX.1630).
- One owner remains, or a parity fixture is red when either side changes alone.

## Validation

- `test_bridge_one_owner.py`: the two rules agree on the fixture rooms.

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

Named checks: tests/test_bridge_one_owner.py asserts that the found tool's way rules keep no second bridge-only deck_pair() or lean() apart from the bake's deck_of().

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

## Refresh 2026-12-22

Still true on main 9bb3d5e71c: `deck_pair()` at tools/found_gd/ways/way_rules.gd:472 and `lean()` at :574. The template above was never filled; the title is the whole request.

## Note 2026-12-23

Decided by the Bugfixing session, 2026-12-23: the found tool's way rules are ported to the bake's behaviour (ADR 0408 names the bake the owner); the rules fallback stays. Accepted change of the --rules path: 99 free climbs and ladders keep their kind, and the pier 110713 is a deck. The shipped game reads the bake's records, so players see no change.

## Note 2026-12-24

Decided 2026-12-24: the side passage question of FIX.1355 in lean() is left to FIX.1624 and recorded as a known difference.

## Independent review 2026-12-24 · cf169af69b0c · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: cf169af69b0c
- verdict: land
- check: test_bridge_one_owner.py
- source: <storage>/topics/bugfixing-1223/review-1208.md; review started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · acfb7a9b131f · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: acfb7a9b131f
- verdict: land
- check: test_bridge_one_owner.py
- source: <storage>/topics/bugfixing-1223/review-1208.md; judged at cf169af69b, since then only the merge of main, tiers.txt and the smoke's uid
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

2026-12-24: held back from landing; conflicts with merge/next-bake-1224-housekit in tools/found_gd/ground/ground_ways.gd and tools/found_gd/ways/way_rules.gd. After the bake lands: merge main into the branch, repeat the gate and the deck pair comparison, send the new SHA.

## Independent review 2026-12-24 · 43b416a112e8 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: 43b416a112e8
- verdict: land
- check: test_bridge_one_owner.py
- source: <storage>/topics/bugfixing-1223/review-1208.md; the reviewer judged cf169af69b; since then only merges of main (two conflicts, read by the Bugfixing session, not by the reviewer) and the parity test's stand-in world
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
