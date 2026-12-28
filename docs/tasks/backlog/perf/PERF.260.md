---
id: "PERF.260"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Compare identical floor candidates and durations with fresh and reused door lists and transforms."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Compare crowd_smoke candidates with a reference using the original individual checks."
deep_check: "Check blocked doors, room transforms and crowded placement on the same laptop route."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
landed: "15abd63abb0c 2026-12-27"
landed_work: "5b51a213d27b"
review: {"reviewer": "review260", "model": "gpt-6.3-astra", "day": "2026-12-27", "sha": "5b51a213d27b", "verdict": "land", "check": ["crowd_smoke"], "measured": "1452 crowd floor candidate checks on Arch, single 6535 us and prepared 4857 us. Candidate membership, measured floors and fresh placement passed.", "remaining": "Online laptop effect unmeasured.", "source": "<storage>/topics/runtime-review-1227/review260.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "landed": "15abd63abb0c 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.260 — Prepare crowd floor checks once per candidate pass
## Goal and scope

The user, 2026-12-27, after the room entry review, “Oh, continue with all of that. looks like you found some of the problems.
Keep the C++ option in mind.”

RoomOccupantsFloor rebuilds input arrays and inverts the room transform for each candidate. Prepare those values once per pass in the same room.

## Acceptance

- Keep FigureFloor as the authority for legal placement. Preserve candidate order and shared door clearance.
- Keep nothing between passes. The online team retains size search and layout invalidation.

## Validation

Compare identical floor points with and without preparation. Check scale, obstacle, door and view changes. Remeasure crowded frames on the same laptop route.

## Decisions and evidence

Frame 16434 recorded 102 ms in crowd work. The probe does not isolate candidate preparation. Consider native code only for measured computation left after eliminating repeated work.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-27 · 5b51a213d27b · review260

- reviewer: review260
- model: gpt-6.3-astra
- day: 2026-12-27
- sha: 5b51a213d27b
- verdict: land
- check: crowd_smoke
- measured: 1452 crowd floor candidate checks on Arch, single 6535 us and prepared 4857 us. Candidate membership, measured floors and fresh placement passed.
- remaining: Online laptop effect unmeasured.
- source: <storage>/topics/runtime-review-1227/review260.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
