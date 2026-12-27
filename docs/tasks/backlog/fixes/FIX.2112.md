---
id: "FIX.2112"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Ten map edits 1227"
verification: {"scenario": "The form keeps and sends an optional contact; a filed ticket has the reporter tag and never the contact"}
topic_plan: "self"
fast_check: "finds_share_smoke, tests/test_finds_pull.py"
deep_check: "quick_gate landing on the tip"
stage: "in-progress"
branch: "fix/ticket-reporter-id-1227"
worktree: "mume3d-reporter-id-1227"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-reporter-id-1227", "branch": "fix/ticket-reporter-id-1227", "started": "2026-12-27T18:54:46Z"}
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
review: {"reviewer": "independent Sonnet review, third pass", "model": "claude-sonnet-5-5", "day": "2026-12-27", "sha": "6ed158f504", "verdict": "land", "check": ["test_finds_pull.py", "finds_share_smoke", "window_place_popup_smoke"], "source": "<storage>/mapedits-1227/ten/review-215-2112b.md", "topic": {}, "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
---

# FIX.2112 — A pulled ticket does not say who reported it, and a player cannot leave a contact for questions
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The data collection form has one optional contact line; the contact is kept, sent with each request, and removed by opting out.
- `finds.py review` shows the character name, install tag and contact of each waiting request.
- A filed ticket holds the install tag as `reporter`, and never the contact or the character name.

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

## Request 2026-12-27

The user: "Fix the skill pulling tickets, always pull the ID or char name of the one reporting. For feedback and to be able to ask questions"; "Not the who command, really. We would better ask whom to contact for feedback in the agreement form"; "Like discord handle or email or something"; "Or mume char name"; "We have a form, its asked once". Acceptance: the form has one optional contact line; the contact goes with each request; review shows character name, install tag and contact; a filed ticket (public) holds only the tag as reporter, the contact stays in <keep>/finds/remote/contacts.json. Check: finds_share_smoke, tests/test_finds_pull.py.

## Independent review 2026-12-27 · 3d7eb1ac6c · independent Sonnet review, second pass

- reviewer: independent Sonnet review, second pass
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: 3d7eb1ac6c
- verdict: land
- check: test_finds_pull.py
- remaining: game smokes, picture of the form, landing gate
- source: <storage>/mapedits-1227/ten/review-215-2112b.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80

## Independent review 2026-12-27 · 6ed158f504 · independent Sonnet review, third pass

- reviewer: independent Sonnet review, third pass
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: 6ed158f504
- verdict: land
- check: test_finds_pull.py, finds_share_smoke, window_place_popup_smoke
- source: <storage>/mapedits-1227/ten/review-215-2112b.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80
