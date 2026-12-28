---
id: "PERF.251"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Check exact ordered target parity and total preparation cost across small and crowded rooms."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Compare exact_for for duplicated names, keyword conflicts, labels, departures, reordered or retyped people and missing names."
deep_check: "Compare room list work at increasing population sizes with identical target strings."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
landed: "c7fdde914b33 2026-12-27"
landed_work: "c7fdde914b33"
review: {"reviewer": "review251", "model": "gpt-6.3-astra", "day": "2026-12-27", "sha": "c7fdde914b33", "verdict": "land", "check": ["exact_target_smoke", "room_card_smoke"], "measured": "Mean us per list over 16 runs on Arch, single vs batch by occupancy. 1 person 19.5 vs 20.2, 8 people 562.5 vs 103.7, 24 people 2999.4 vs 192.2. Same targets and entries.", "remaining": "Online laptop effect unmeasured.", "source": "<storage>/topics/runtime-review-1227/review251.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "landed": "c7fdde914b33 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.251 — Build exact person targets once per room list, in room order
## Goal and scope

The user asked for a runtime review of data structures and repeated room work on 2026-12-27.
RoomChars owns exact target resolution. Repeated HUD room lists currently split every occupant name for each row.

## Acceptance

- Return the same label or numbered name as exact_for for every person, including repeated words and shared labels.
- Rebuild from current room order on each listing and leave the command path and gameplay unchanged.
- Compare growing room populations with and without repeated scans, including a one-person room.

## Validation

Compare legacy and batch results under exact_target_smoke and test the actual listing path.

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

## Independent review 2026-12-27 · c7fdde914b33 · review251

- reviewer: review251
- model: gpt-6.3-astra
- day: 2026-12-27
- sha: c7fdde914b33
- verdict: land
- check: exact_target_smoke, room_card_smoke
- measured: Mean us per list over 16 runs on Arch, single vs batch by occupancy. 1 person 19.5 vs 20.2, 8 people 562.5 vs 103.7, 24 people 2999.4 vs 192.2. Same targets and entries.
- remaining: Online laptop effect unmeasured.
- source: <storage>/topics/runtime-review-1227/review251.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
