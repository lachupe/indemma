---
id: "FIX.2348"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"
verification: {"scenario": "Each view resizes itself or keeps the dragged size, by its own box"}
topic_plan: "self"
fast_check: "hud_resize_smoke"
deep_check: "log_settings_smoke"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "44de256e4b93", "verdict": "land", "check": ["hud_resize_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-size.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
stage: "handed-over"
branch: "fix/reports-late3-1229@44de256e4b93aa09c46eb7624f7a18a9a16d0840"
worktree: "mume3d-hs-map"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "machine": "archalpha", "worktree": "mume3d-hs-map", "branch": "fix/reports-late3-1229@44de256e4b93aa09c46eb7624f7a18a9a16d0840", "started": "2026-12-29T19:46:46Z"}
---

# FIX.2348 — The Log and the Transcript can be told, each for itself, to size themselves again
## Goal and scope

Request: the user, 2026-12-29: "How do i tell it (log or transcript separately, to auto-resize? Original idea was to let room info and
log/transcript to grow vs each ither. Transcript however needs more space".
Outcome: one tick box each for the Log and the Transcript; dragging switches it off for that view, a double click on the edge switches it on.
Follows MAPEDIT.1652, 1756 and 1759.

## Acceptance

- "Auto-resize Log" and "Auto-resize Transcript" stand in the Log & Transcript settings and work apart from each other.
- Dragging an edge switches only that view's box off; a double click on the edge switches it on.
- The room info takes the height of its text; the view on auto takes the rest; the Transcript keeps at least half the screen's height.
- The width on auto does not change when the fight line appears.
- An existing Log keeps its size after the update.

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

## Independent review 2026-12-29 · 44de256e4b93 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 44de256e4b93
- verdict: land
- check: hud_resize_smoke
- remaining: none
- source: storage/tmp/hardening/review-size.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
