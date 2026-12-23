---
id: "FIX.1181"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A room grouped into a space keeps no world position line in the saved overlay"}
topic_plan: "self"
fast_check: "an editor smoke of the grouping save"
deep_check: "tools/quick_gate.sh --landing"
landed: "3ab41db6dc67 2026-12-23"
landed_work: "ab81e8e34c24"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "Sonnet worker of the Bugfixing session", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "ab81e8e34c24", "verdict": "land", "check": ["space_verbs_smoke"], "source": "<storage>/topics/bugfixing-1223/review-edit.md; the reviewer judged 80694f9db5c7, and the ticket's commits in ab81e8e34c have the same git patch-id (compared by the Bugfixing session)", "landed": "3ab41db6dc67 2026-12-23", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-23"
---

# FIX.1181 — Editor: a room grouped into a space keeps its old world position line in the user's overlay
## Goal and scope

Request: the user, 2026-12-16, on four stale lines in data/world_overlay.json: "Yes, remove lines that lost space. Likely editor bug".
Outcome: when rooms are grouped into a space (or a frame they were placed in goes away), the editor drops or reframes those rooms' older position and size lines in the overlay it saves, so no line is left made in a frame the room no longer stands in.
Depends on: none
Constraints: ADR 0183 (no run writes the checkout); data/world_overlay.json is the user's own overlay.

Fact and owner: new: editor overlay save.

## Acceptance

- Group two rooms that hold world position lines into a new space in the editor and save: the saved overlay holds no line for them made in the world.
- hand_lines_fresh_smoke stays green after such an edit is promoted.

## Validation

hand_lines_fresh_smoke, hand_edits_hold_smoke; an editor smoke for the grouping save.

## Decisions and evidence

- 2026-12-16: hand_edits_hold_smoke and hand_lines_fresh_smoke named four lines of data/world_overlay.json dating from 2026-09-29 or earlier: mume:11988921 and mume:2064268 (world positions, now in space:road-to-the-hill), mume:2137388 (world position, now in space:a-mill-yard), mume:3180603 (frame enclosed:mume:11733425, no longer made; MAPEDIT.886). The user had them removed (branch fix/verifier-reds-1216). The same kind of line was removed by hand on 2026-10-04, 2026-11-01 and 2026-11-28.

## Handoff / resume

Updated: 2026-12-16 CET. Next action: find where the editor creates a space and saves the overlay; drop or reframe the grouped rooms' lines there.

## Independent review 2026-12-23 · 80694f9db5c7 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 80694f9db5c7
- verdict: land
- check: space_verbs_smoke
- source: <storage>/topics/bugfixing-1223/review-edit.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-23 · ab81e8e34c24 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: ab81e8e34c24
- verdict: land
- check: space_verbs_smoke
- source: <storage>/topics/bugfixing-1223/review-edit.md; the reviewer judged 80694f9db5c7, and the ticket's commits in ab81e8e34c have the same git patch-id (compared by the Bugfixing session)
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
