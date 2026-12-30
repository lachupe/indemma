---
id: "FIX.2026"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "one_building_map_smoke and verify actual deck versus river elevation and both routes"}
topic_plan: "self"
fast_check: "Compare the solver and stored layout"
deep_check: "Check both levels in the combined world"
track: "House kit track"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a"]
landed: "1975294f312c 2026-12-30"
review: {"reviewer": "closing-reviewer-1229", "day": "2026-12-29", "sha": "3d34eecb03a3", "verdict": "land", "check": ["one_building_map_smoke"], "source": "storage/topics/house-kit-tickets-1229/closing-review.md", "topic": {}, "recorded_by": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "landed": "1975294f312c 2026-12-30"}
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.2026 — one_building_map_smoke is red on main: two Rivendell rooms overlap on one storey (7988 and 8035)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Prove that the bridge deck at 8035 clears 7988 and both levels remain reachable. Check the combined plans and the generated world.
- Keep the overlap check strict for genuinely intersecting rooms. No room-specific exceptions.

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

## Finding

Measured on main c7a5ea6b09 on 2026-12-27: storage/rented/results/probe-main-1747-compare-1227-1227-082841-2036792. Find when it began and cure the rule, not the named rooms.

## Overlap

The Rivendell sessions are changing this layout (integration/rivendell-finish-1227): ask them before work, and look again after their landing.

## Independent review 2026-12-29 · 3d34eecb03a3 · closing-reviewer-1229

- reviewer: closing-reviewer-1229
- day: 2026-12-29
- sha: 3d34eecb03a3
- verdict: land
- check: one_building_map_smoke
- source: storage/topics/house-kit-tickets-1229/closing-review.md
- recorded_by: bc410bdf-7d74-5f6b-bc84-caa0fd7f992c

## House kit check 2026-12-30

Fix 3d34eecb03 is on main. The bridge 8035 lies 3.85 m over 7988, both keep their ways, and the review of 29 December read one_building_map_smoke with no rooms over each other and said land.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
