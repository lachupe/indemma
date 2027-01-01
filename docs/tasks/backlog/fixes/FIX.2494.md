---
id: "FIX.2494"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "test_vertical_ways_census green with ceiling 0"}
topic_plan: "self"
fast_check: "test_vertical_ways_census"
deep_check: "quick_gate --landing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
landed: "75bf28ed1607 2027-01-01"
landed_work: "75bf28ed1607"
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2494 — 95 arrows of ways up in caves stand inside the rock, by the census (test_vertical_ways_census is red on main)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: no arrow of a way stands inside a cave's rock, and the census says so truthfully.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- It is proven whether the 95 arrows stand in the rock in the game or the census misreads them.
- test_vertical_ways_census is green with its ceiling of 0 unchanged.
- A made-up arrow in the rock is still found.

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

## Note 2026-12-31

Found 31 Dec 2026 while testing the next bake's branch; red on plain main 7905a77fa8 too, no gate picks the module. arrow_buried 95, the ceiling in tests/way_plate_ratchet.json is 0 and stays. 93 are ways up (hole 53, slope 11, climb 9, tree 8, trapdoor 6, ladder 4, stairs 2), each in another small cave; all lie 1.9 to 3.0 under a rock top at about 3.3 over the floor, the height of a cave wall's cap: one cause, not 95. First question: do the arrows really stand in the wall in the game (one picture of 98621 up and 122639 up), or does the census read the cap where the shell now cuts an opening for the way? Then when it began: which bake raised it from 0. Rows: storage/topics/bugfixing-1230/arrows-main.json (python3 -m bake.tools.vertical_ways_census --json).

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
