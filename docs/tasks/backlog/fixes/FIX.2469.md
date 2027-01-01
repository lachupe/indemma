---
id: "FIX.2469"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "The doored stair is planned as steps, not as a ladder"}
topic_plan: "self"
fast_check: "Python tests of ground_placed"
deep_check: "quick_gate --landing"
landed: "556811efb120 2027-01-01"
landed_work: "0147944b0aa4"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Gemini Neon", "day": "2026-12-31", "sha": "0147944b0a", "verdict": "land", "check": ["test_cave_shell_ways.py", "test_ground_ways.py"], "remaining": "Not seen in the engine at review; it needs a bake to show.", "source": "<storage>/topics/bugfixing-1230/reviews/review-369.md", "landed": "556811efb120 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2469 — A stair behind a door between two rock rooms on one storey becomes a ladder
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: A stair the room's words tell of keeps its steps when it lies behind a door between two rooms drawn by the cave shell; ladders the words tell of stay ladders.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The doored stair named in the note is planned as steps, not as a ladder.
- A whole-map count of changed ways, each right by its room's words.
- A rule test is red before and green after.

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

Two rooms drawn by the cave shell, side by side on one storey, with a stair behind a door between them and a floor three units apart: bake/ways/ground_placed.py planned() lets a doored step climb inside the rock only when its kind is a slope (closed_step, pair_kind); a stair falls to climb_at_side() and is placed as a ladder, though the room's words say stairs (way_said). Seen in the new world of bake1231b since FIX.2246 gave three staircase rooms to the shell; before it a flight of steps stood there. Direction and way still work. Outcome: a stair the words tell of keeps its steps. Needs a bake (step 6c on), so for the next one.

## Note 2026-12-31

Gate still owed: tools/quick_gate.sh --landing on 556811efb1 waited over an hour for a gate token and was stopped. Independent review also owed. Branch pushed; no PLEASE LAND sent.

## Note 2026-12-31

31 Dec: fix/ways-next-0101 @ 0147944b0a, review 369 LAND (the hold of review 366 is cured). Waits to be joined for the bake after the shared one; owed then: cave_secret_patches_smoke, cave_way_drawn_smoke, hidden_flight_smoke, and a look after the bake.

## Independent review 2026-12-31 · 0147944b0a · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Gemini Neon
- day: 2026-12-31
- sha: 0147944b0a
- verdict: land
- check: test_cave_shell_ways.py, test_ground_ways.py
- remaining: Not seen in the engine at review; it needs a bake to show.
- source: <storage>/topics/bugfixing-1230/reviews/review-369.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
