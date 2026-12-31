---
id: "PERF.259"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Count leaf lookups and verify same rendered doors after transitions."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "door_state_smoke with changed rooms and shared openings."
deep_check: "Compare exclusive door reader time on the same laptop route."
review: {"reviewer": "review259", "model": "gpt-6.3-astra", "day": "2026-12-27", "sha": "4ffc75f05471", "verdict": "land", "check": ["door_state_smoke", "doors_smoke"], "measured": "3 open directions on first entry took 3 leaf lookups, formerly 6 by control flow. Arrival and door tests passed.", "remaining": "Online laptop effect unmeasured.", "source": "<storage>/topics/runtime-review-1227/review259.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
user_word: {"quote": "Close all, then", "day": "2026-12-31", "source": "session Performance tickets, answer to the question whether these fourteen may be closed", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# PERF.259 — Resolve open door views once per Room.Info transition
## Goal and scope

The user, 2026-12-27, after the room entry review, “Oh, continue with all of that. looks like you found some of the problems.
Keep the C++ option in mind.”

DoorState resolves each open direction twice on arrival, first to retain the same door and then to draw it. Reuse the resolved pairs within a single call.

## Acceptance

- Resolve each open direction once. Keep adjacent leaves, animation state and currently hidden views consistent.
- Retain no references between messages.

## Validation

door_state_smoke counts lookups on arrival and verifies door transitions.

## Decisions and evidence

The old reader median was 4.10 ms, including panel updates and other work. No whole-frame saving inferred.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-27 · 4ffc75f05471 · review259

- reviewer: review259
- model: gpt-6.3-astra
- day: 2026-12-27
- sha: 4ffc75f05471
- verdict: land
- check: door_state_smoke, doors_smoke
- measured: 3 open directions on first entry took 3 leaf lookups, formerly 6 by control flow. Arrival and door tests passed.
- remaining: Online laptop effect unmeasured.
- source: <storage>/topics/runtime-review-1227/review259.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Audit against git 2026-12-27

Checked against git: 4ffc75f054 (perf/259-doors-1227) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Performance neighbours, who can pick it up again for what is left. Its last stage note was: DoorState only, independent. Pre-nb2 per f66680a0ca8c. Landing checks green. Laptop frame-time effect unmeasured.

## Closing reason 2026-12-31

In the game since 4ffc75f054: door views resolved once. Its effect on the laptop was not measured.

## Closed by the user, 2026-12-31

> Close all, then

Source: session Performance tickets, answer to the question whether these fourteen may be closed. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
