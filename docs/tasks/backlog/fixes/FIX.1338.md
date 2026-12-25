---
id: "FIX.1338"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "From outside 21052, 21107 and 98306 a shut door shows one leaf and blocks, and it opens"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "A bake test fails for any doored way given to a model whose measured face has no leaves"
deep_check: "All doored rows of the baked world: the drawer is a model only where data/model_doors.json gives that face a leaf"
implementers: ["91013d92-6920-40ba-89b2-c14c56704d00", "House kit"]
landed: "cc159cf77cc9 2026-12-22"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1338 — Three houses have no door outside: the model that draws the way carries no leaf (21052 north, 21107 north, 98301 north)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `drawer_of()` in `bake/edges/way_sides.py` gives a doored way to a model only where the model's face carries a leaf. Otherwise the way keeps an ordinary leaf.
- From outside each of the three houses a shut door shows and blocks. Inside stays as FIX.1327 leaves it.
- A bake test fails on any such row, without a list of rooms.

Found by the review of FIX.1327 (`<storage>/topics/feat-633/review-43/claude-1221/review-1327.md`, finding 1). Needs a bake: joins the next shared package.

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

## Note 2026-12-21

Independent review 2026-12-21: HOLD. 21052 and 21107 north seat the leaf behind the house front (side_stretches.py:641). Back with goal 1.

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NOT-FIXED (partly: the three reported houses are fixed) fix: 6ac1dfd3fc, cbd36dee8b; check: test_edges_sides (ran), test_way_window_gates (ran), test_leaf_seat (ran); baked rows 21052, 21107, 98301 now draw way_object. why: acceptance line 1 (a model draws only where its face has a leaf) was done for one-frame doors only (bake/edges/way_sides.py:281). Commit 6ac1dfd3fc: "39 ways of that kind have a model with no measured leaf and need pictures first". A HOLD note of 2026-12-21 stands in the record (its point is addressed by cbd36dee8b). Suggest: split the cross-frame doors into a new ticket, then close. not checked: which of the cross-frame model rows really look doorless (my own wider count was not reliable).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
