---
id: "FIX.1692"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "bake check finds no deck up a tree under its ground clearance", "judgement": "independent review of the rule and the per-deck floors"}
topic_plan: "self"
fast_check: "tests/test_aloft_land.py"
deep_check: "bake verification of decks over their land"
implementers: ["Bake", "d869c508-761f-535d-9205-e0d6efccbc04"]
landed: "0972aa08ada4 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1692 — Platforms up in trees lie inside the hill: 107060 Grey, Silky Ladders and 111335 Atop Tangled Boughs 8 under the ground since the bake of 12-25
## Goal and scope

Request: the decks of rooms up trees lie inside the hill after the bake of 12-25 (see Note).
Outcome: a deck up a tree stands clear over the highest land under its rect and over its ladder's lower room; joined decks rise together; a bake check fails on a deck under its ground.
Depends on: FIX.1367
Constraints: bake rules 5.9, 5.10, 5.11; needs a bake, which a worker does not run.

Fact and owner: land.under_aloft (bake/land/fine_stage.py).

## Acceptance

- No deck up a tree lies under the land under its rect plus the clearance: the bake check reads the finished data and passes.
- Decks joined by a level way keep their relative floors; ways, ladders, models and fronts follow the one record.
- tests/test_aloft_land.py covers the rule and is red without the fix.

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

## Note 2026-12-25

New with the bake dbc409381a. FIX.1367 (ae32f7d28c, 274a1d1df4) stopped laying land to the deck of a room up a tree: the deck is a fixed floor (heights.json fixed, kind aloft) and the ground is the land round it. The decks kept the floor the solver gives, which the land used to be cut down to. Where that floor is lower than the land round it the deck is now inside the hill. Floor less ground at the room's middle, from a probe of the landed world: 107060 -8.32, 111335 -8.04, 114153 -2.02, 107065 -1.93, 116140 -0.30, 114152 -0.09, 20932 -0.09; hardly over it: 116139 +0.09, 107059 +0.50. The other 16 measured stand 1.8 to 5.6 over it; 22493 was not in the probe. No picture yet. By the rule in facts.json land.under_aloft the ground is right and the deck is wrong: a deck up a tree must stand clear over the land under its whole rect (and over the room its ladder comes from), with the ways between neighbouring decks following. Wanted: that rule in the solve or in bake/land/fine_stage.py fine_stamp, and a bake check that fails on a deck under its ground. NEEDS BAKE. Findings: storage bake-review-1221/checks/after-bake-map-reds-1225.md, Round 2.

## Note 2026-12-25

Review 2026-12-25 of the first version (2249874081): HOLD. At 107059, 107060, 107065 and 111335 the land is at fault, not the deck: since FIX.1367 a deck owns no plate, so its cell counts as free land and neighbours' word walls are laid into it (bake/planes/planes_region.py:960, lay_on in bake/planes/word_cliffs.py). Decks elsewhere do need the raise. Rework in hand on the same branch. Review: storage bake-review-1221/checks/review-1692-1225.md

## Note 2026-12-25

Reworked: fix/aloft-decks-1692-1225 @ 0972aa08ad; replay 0 faults of 26 decks (17 before); second independent review running. The pair 107060/107061 is FIX.1693.

## Note 2026-12-25

Second independent review: LAND at 0972aa08ad, merged into merge/bake-1225. The bake's aloft_decks check must confirm it (nine decks at 2.00-2.02 against 2.0). Look after the bake: 109115/109116, 111358/111360, 114146, 115278. Left: FIX.1693, FIX.1694.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
