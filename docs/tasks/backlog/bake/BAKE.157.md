---
id: "BAKE.157"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "a hand edit neither call reads gives both kept results back, about 56 s less in step 5"}
topic_plan: "self"
fast_check: "tests/test_call_cache.py"
deep_check: "names of both entries on the real map; next bake with a hand edit"
implementers: ["85466093-9a85-4a40-b4b0-d794dca78c4d", "Bake worker", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "d5455aa89693 2026-12-27"
landed_work: "d5455aa89693"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.157 — Two kept calls of the land step name every hand layer and run again for any hand edit: about 56 seconds a bake
## Goal and scope

Request: the user, 2026-12-21: "So, can the step take a change detection protected (cheaply) input, only recalculate what is required." and "Code changes -> everyone after just says, OH all changed!"
Found by the study of the land step (`<storage>/bake-review-1221/steps/5e-houses-sides-outputs.md`) and again by the Bake session on 2026-12-22.

The land step keeps the results of two whole-map calls between bakes: the coarse bodies (`bake/coarse_plan/coarse_bodies.py` `coarse_plan()`, about 36 s) and the
side plan (`bake/side_pieces/side_compose.py` `side_plan()`, about 20 s). `call_cache.kept()` (`bake/shared/call_cache.py`) notes by itself what such a call opened. But both callers also hand it a
list of files that must be the same, and that list is every file under `data/overlays/` (`files_under(overlays_dir)`). So any hand edit makes both again, also one that neither of them reads:
144 commits touched that folder in the two weeks before 21 December, and 13 of its files are drafts that no code reads. After one gem was moved the side plan came out byte for byte the same.

Outcome: a kept call names what its making used and nothing else. The parameter `named` of `call_cache.kept()` goes, and with it the three lists of files its callers hand over (the third is
`bake/surface/desolation.py` `record()`).
Not in scope: which parts of a layer the two calls read (BAKE.105, the adapter for tables and hand layers), a kept result per edge.

Depends on: BAKE.154 (one way to record a making, rule 4.9), BAKE.102 (the side plan's second run goes).
Constraints: ADR 0459 (code that ran), ADR 0525 (kept results), rules 3.2, 4.1 and 4.9 of `docs/contracts/bake-rules.md`. The kept entries of both calls are made once more by the first bake.

Fact and owner: none changes.

## Acceptance

- `call_cache.kept()` takes no list of files; what a result names is what its making opened, read at an import or got from memory.
- A changed hand layer that neither call reads gives both results back; one that they read makes them again.
- The files both calls name on the real data, before and after, stand here.

## Validation

Named checks: `test_call_cache.py` (a file the call never opened keeps the entry; a file read by a worker process, at an import and from a memo each miss when they change).
Measured: the names of both entries on the real map, and their two lines in the step 5 log of the next bake with a hand edit.

## Decisions and evidence

- 2026-12-22, Bake session: the list goes instead of being made shorter by hand, because rule 4.4 forbids lists of inputs kept by hand.
- To look at first: `_Record` in `call_cache.py` replaces `open()` in the calling process only. What a forked worker, numpy or an import opens comes through `code_ran.span()` (`data_sums()`). The test above must show all three before the list goes.

## Handoff / resume

Updated: 2026-12-22 08:55 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: a worker of the Bake session after BAKE.154 and BAKE.102 have landed
Blockers / unverified: the seconds are from the study of 21 December

## Note 2026-12-26

Independent review of 41c2689330: HOLD. A file absent when the entry was made gives a stale hit (desolation.record(): 791 records read back, 1490 fresh). Back with the worker: record failed lookups and folder listings, raise VERSION, two tests. Review: storage/bake-review-1221/review-157.md

## Note 2026-12-26

Real-map call_cache entry file counts before vs after (perf/bake-157-1226 @ 593111fb5a): coarse_bodies 412 -> 366 total (52 whole overlay files incl. drafts -> 7: found.json, gems_hand.json, land_hand.json, landmarks_hand.json, layout_hand.json, massifs.json, readings_land.json.gz; 108 keyed overlay parts; listed=['map/rooms']); side_compose 253 -> 207 total (52 whole overlay files incl. drafts -> 7: found.json, land_hand.json, landmarks_hand.json, layout_hand.json, massifs.json, readings_land.json.gz, sides_hand.json; 115 keyed overlay parts; listed=['map/rooms']); desolation 184 -> 183 total (1 whole overlay readings_land.json.gz; 105 keyed overlay parts; listed=['map/rooms']).

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
