---
id: "FIX.2080"
kind: "fix"
status: "open"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "Group and comms colours"
verification: {"scenario": "A tell, group tell or say names its speaker once in Communications"}
topic_plan: "self"
fast_check: "log_hookup_smoke"
deep_check: "landing gate"
implementers: ["Group and comms colours", "a8358f32-4336-57b9-99e6-a54794557bfe"]
stage: "in-progress"
branch: "fix/group-comms-1227"
worktree: "mume3d-group-comms"
assignment: {"session": "a8358f32-4336-57b9-99e6-a54794557bfe", "name": "Group and comms colours", "machine": "archalpha", "worktree": "mume3d-group-comms", "branch": "fix/group-comms-1227", "started": "2026-12-27T14:19:59Z"}
---

# FIX.2080 — Communications says a speaker's name twice: Kwadir: Kwadir tells you
## Goal and scope

Request (the user, 2026-12-27): "Also remove Kwadir: Kwadir tells XXX"
Outcome: a line in Communications names its speaker once; the name stays the link that filters by speaker.

## Acceptance

- A tell, group tell, say, yell or narrate shows `Kwadir tells you ...`, without `Kwadir:` before it.
- The name in the line is still the speaker link; a line that does not name its speaker keeps the name before it.
- Bold or coloured names and accents (Kwadír) count as the same name.

## Validation

A smoke on the drawer's text for the live order of messages.

## Decisions and evidence

src/runtime/hud/comms_drawer.gd rebuild(): the check `body_bb.begins_with(name + " ")` fails when the body starts with markup (`[b]Kwadír[/b] tells`), so the name is written before it again.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: the worker of fix/group-comms-1227 (same code as FIX.2061)
Blockers / unverified: none

## Independent review 2026-12-27 · b8e0dd219b3d · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: b8e0dd219b3d
- verdict: land
- check: log_hookup_smoke
- source: <storage>/reviews-1227/review-group-comms.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
