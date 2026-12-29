---
id: "FIX.2026"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "01a2b484-7cd8-7d62-942e-dcd483625d8a"
verification: {"scenario": "one_building_map_smoke and verify actual deck versus river elevation and both routes"}
topic_plan: "self"
fast_check: "Compare the solver and stored layout"
deep_check: "Check both levels in the combined world"
stage: "in-progress"
branch: "fix/rivendell-bridgecheck-1227"
worktree: "mume3d-rivendell-bridgecheck-1227"
stage_note: "Verify against nb3 input, no gate during package."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "machine": "archalpha", "worktree": "mume3d-rivendell-bridgecheck-1227", "branch": "fix/rivendell-bridgecheck-1227", "started": "2026-12-27T10:34:23Z"}
track: "House kit track"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a"]
review: {"reviewer": "closing-reviewer-1229", "day": "2026-12-29", "sha": "3d34eecb03a3", "verdict": "land", "check": ["one_building_map_smoke"], "source": "storage/topics/house-kit-tickets-1229/closing-review.md", "topic": {}, "recorded_by": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"}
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
