---
id: "FIX.1226"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Packages yield to gate landings queued before them"}
topic_plan: "self"
fast_check: "tests/test_land_queue.py"
deep_check: "none: landing scheduler rule"
landed: "4e7fba48855c 2026-12-20"
proven: "9f2a4f675b50 2026-12-20 test_land_queue.py"
proof_landing: "4e7fba48855c 2026-12-20"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer 190cd574 (Antigravity subagent)", "day": "2026-12-20", "sha": "4e7fba4885", "verdict": "land", "check": ["test_land_queue.py"], "source": "reviewer's own transcript, Antigravity session 190cd574 (verdict PASS); it judged the diff of 4e7fba4885, compared line by line on 2026-12-22", "landed": "4e7fba48855c 2026-12-20", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1226 — Gate landings starve behind back-to-back packages
## Goal and scope

Request: the user, 2026-12-17: "The board seems to be broken - there are some jons running for 3 hours?" Found by the
Orga session the same day: nothing was dead; gate landings starved. land-labhalls waited 199 min, land-feat653b/654b
and land-perf135 77 min, all in `land.sh --after-package` behind package bake1217w, which started at 13:22 right after
bake1217v; bake1217x already waited on bake1217w, so each landing would see a package again. The coordinator chained
bake1217x-b behind the four landings by hand (13:31) and asked for this ticket.
Outcome: a package never starts while gate landings queued before it are waiting; packages still go before landings
queued after them. Excluded: the order among packages.
Depends on: none
Constraints: ADR 0140 (one builder, batched bakes), packages-first rule in docs/manual/landing.md.

Fact and owner: none; landing tools.

## Acceptance

- With a package running and gate landings A, B waiting (--after-package), a package queued after A and B starts only
  after A and B have landed or failed.
- A gate landing queued after a package waits for that package, as today.
- No landing waits longer than one package plus the landings queued before it.

## Validation

- `tests/test_land_queue.py`

A Python test of the queue order in tools/land.sh / tools/land_package.sh (or the queue they share), with fake jobs.

## Decisions and evidence

Evidence: storage/jobs/land-labhalls.log, land-feat653b.log, bake1217x.job (2026-12-17 13:2x).

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: an owner reads the waiting logic in tools/land.sh (--after-package) and tools/land_package.sh
Blockers / unverified: none

## Independent review

Reviewer: fresh reviewer 190cd574, 2026-12-20. Handed over at 4e7fba4885; the message names no separate SHA for the review. That is the landed commit. Verdict: PASS. Original: status board, message 727543997815, from agy-ca702afd.

## Independent review 2026-12-20 · 4e7fba4885 · fresh reviewer 190cd574 (Antigravity subagent)

- reviewer: fresh reviewer 190cd574 (Antigravity subagent)
- day: 2026-12-20
- sha: 4e7fba4885
- verdict: land
- check: test_land_queue.py
- source: reviewer's own transcript, Antigravity session 190cd574 (verdict PASS); it judged the diff of 4e7fba4885, compared line by line on 2026-12-22
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
