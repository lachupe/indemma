---
id: "FIX.2080"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A tell, group tell or say names its speaker once in Communications"}
topic_plan: "self"
fast_check: "log_hookup_smoke"
deep_check: "landing gate"
implementers: ["Group and comms colours", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "5294939f9903 2026-12-27"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2080 — Communications says a speaker's name twice: Kwarin: Kwarin tells you
## Goal and scope

Request (the user, 2026-12-27): "Also remove Kwarin: Kwarin tells XXX"
Outcome: a line in Communications names its speaker once; the name stays the link that filters by speaker.

## Acceptance

- A tell, group tell, say, yell or narrate shows `Kwarin tells you ...`, without `Kwarin:` before it.
- The name in the line is still the speaker link; a line that does not name its speaker keeps the name before it.
- Bold or coloured names and accents (Kwarín) count as the same name.

## Validation

A smoke on the drawer's text for the live order of messages.

## Decisions and evidence

src/runtime/hud/comms_drawer.gd rebuild(): the check `body_bb.begins_with(name + " ")` fails when the body starts with markup (`[b]Kwarín[/b] tells`), so the name is written before it again.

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

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
