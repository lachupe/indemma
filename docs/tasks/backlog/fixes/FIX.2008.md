---
id: "FIX.2008"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2008 — murals_smoke red on main: an orc cave hangs the same frieze again within 4.5 m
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

## Evidence

Red on main afe17b05de and 27155dae67 (2026-12-27): 37083 (Shaman's Chamber) hangs orc-frieze-crimson-runes 0.39, 3.20 and 3.93 m apart; other orc cave rooms in the first run: 38150, 37470, 37976, 37977, 7881. Came with the orc caves of FEAT.776 (nb2).

## Note 2026-12-27

Taken by the Orcish caves house kit session. Fixes are already handed over for the second bake of 27 Dec: feat/orc-palisade-776-1227 @ dfd8146951 removes the doubled hand rows in 37083, 38150, 37470, 37976, 37977; fix/orc-rock-pictures-776-1227 @ 84fa0ac7f4 names the rock pictures of 38150 and 7881 (those two failures are gone in its run). The repeats need the bake: murals_smoke is to be run on the baked world before this closes.

## Post-bake murals check

Rented host, baked main deb2541994, 28 December. Logs in storage/rented/results/main-1228-091543-134399/tests. User asked “What about those 3 failing checks, have they been addressed?” Coordinator fbddba362437 requested separate tracking after nb4. Confirm against room evidence before changing behaviour. murals_smoke still reports red-eye-daub twice within 4.5 m, only 0.23 m apart in 38244, Great Hall of the Durghash. Same duplicate on 4f55149a15. Previously named orc rooms did not recur. Check the duplicate while preserving legitimate repeats. Other failures tracked in FIX.2156.
