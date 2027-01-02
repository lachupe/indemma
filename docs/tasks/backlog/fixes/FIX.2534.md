---
id: "FIX.2534"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House Kit Worker"
track: "House kit"
verification: {"scenario": "In rooms 79996-79999, 80000, 80002 and 80003 each column the words call black, basalt or sable is the dark stacked pillar, foot on the floor and head in the vault by measurement"}
topic_plan: "self"
fast_check: "headless column smoke: a single and a set column of a kit hall use the same stacked parts"
deep_check: "landing gate; whole-room look after the next package"
stage: "in-progress"
branch: "fix/weathertop-columns-0102"
worktree: "mume3d-hk-columns"
assignment: {"session": "eb7dd2b7-7266-4e57-be98-6f3921c7e01c", "name": "House Kit Worker", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-hk-columns", "branch": "fix/weathertop-columns-0102", "started": "2027-01-02T03:21:03Z"}
implementers: ["House Kit Worker", "eb7dd2b7-7266-4e57-be98-6f3921c7e01c"]
review: {"reviewer": "review-agent-a6f3177c", "model": "claude-opus", "day": "2027-01-02", "sha": "093a395a86", "verdict": "land", "check": ["wall_kits_smoke"], "remaining": "capture of the hall and the landing gate after bake0102; d43a043b2d (two test lines) came after the review", "source": "hand-back report of a fresh Opus agent the implementer started for this review, read-only, 2027-01-02: land once wall_kits_smoke is green; entered by the implementer", "topic": {}, "recorded_by": "eb7dd2b7-7266-4e57-be98-6f3921c7e01c"}
---

# FIX.2534 — Weathertop's Great Hall: its black basalt columns stand pale and stretched
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In 79996, 79997, 79998, 79999, 80000, 80002 and 80003 every column the words call black, basalt or sable is the dark stacked pillar, its foot on the floor and its head in the vault by measurement.
- No shaft is stretched beyond the rounding of one shaft, whether the column is named alone or in a set.
- 80001, whose words name no column, gets none of its own.
- Halls whose words name no dark column keep the columns they have. The rooms the change reaches are listed on this ticket.
- No new use of the hewn wall kits, no new model, no paid call.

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

## Cause, 2027-01-02

Assigned by House Kit New (board d585a83afb4c). 80001's words and baked props hold no column; the pillar seen there belongs to a neighbour. A set of columns is stacked from the kit's foot, shaft and head (StandingSet); a single one goes through MapProps.fit_standing(), which takes own_pillar() only in a fitted dwarven hall (since 56a0915e99), so elsewhere reach_ceiling() stretches one 3.6 m model to the vault. No rule gives basalt a look. Proposed: a basalt look from the stock town_finish black-stone pillar parts, used by both paths. The user, House Kit New and House Kit Rivendell allowed map_props.gd, standing_set.gd, prop_looks.gd and one smoke (2027-01-02). Open and not in scope: the hall's words mean four black pillars, each room draws its own.

## Rooms reached, 2027-01-02

Measured with the finished word rule on the baked world of 2027-01-01 (rooms with a column prop, not a cave): 79996, 79997, 79998, 79999, 80000, 80002, 80003 (the Great Hall), 79981 ("stout black pillars") and 79982 ("great black pillars") beside it. Caves the words match but the rule refuses: 109768, 109774, 109828, 115893, 115911, 119278. Matching words but no column prop: 8278, 8292, 12243, 109782, 109783. Fitted dwarven halls and the hand-set obsidian columns of the Hall of Lore (37246, 37250, 37252) are untouched.

Bake: none needed to see the fix. Only `facets` and `appearances` of the column kind changed, which the client reads; the bake's input record of `rules.json#kinds/column` will still read as moved (the reviewer's finding).

Smokes on arch: dwarven_hall_smoke green (806 checks); wall_kits_smoke has every column check green and one failure, hobbit_round_door's doorway, which integration/house-kit-next-0101 mended in 9f71baeec2. Open: one capture of the hall and quick_gate --landing, after bake0102 (House Kit New, dd4c6d4f9595).

## Independent review 2027-01-02 · 093a395a86 · review-agent-a6f3177c

- reviewer: review-agent-a6f3177c
- model: claude-opus
- day: 2027-01-02
- sha: 093a395a86
- verdict: land
- check: wall_kits_smoke
- remaining: capture of the hall and the landing gate after bake0102; d43a043b2d (two test lines) came after the review
- source: hand-back report of a fresh Opus agent the implementer started for this review, read-only, 2027-01-02: land once wall_kits_smoke is green; entered by the implementer
- recorded_by: eb7dd2b7-7266-4e57-be98-6f3921c7e01c

## Note 2027-01-02

The nine test_outer_crowns failures seen on this branch fail the same way on its base 4089ea1ed2, so they are not from the columns. Branch fix/weathertop-columns-0102 merged with main c625f2ff3c (bake0102 landed) at de7dc62d26; the landing gate and the two smokes run on arch on the new world. Then one picture of the hall and the hand-over.
