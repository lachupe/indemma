---
id: "FIX.1638"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No window faces a roofed neighbour, a building or rock"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "tests/test_open_air.py"
deep_check: "Look at the inn 3926 in Fornost after the bake"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit", "aabaf842bb54b2f79"]
landed: "33e6b4b6236c 2026-12-25"
landed_work: "75eaca60e239"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1638 — Windows only where there is open air before them: none into a neighbour's wall, another building, or an instance's rock
## Goal and scope

Request: The user, 24 Dec 2026, with a picture of the inn 3926 in Fornost: "SOmething I noticed / The window are quite nice, nut often face in the direction of a wall, other building or in the instance into the rock".
Outcome: One rule: a window stands only where there is open air before it; otherwise a plain wall of the same kit. Measured: of 1011 windowed sides, 205 lie between two rooms with the other roofed, 30 more against a roofed room with no way. The planned houses' windows (tools/house_lab, kit_crown, plot houses) are not in that count.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No window faces a neighbour's roofed room, another building or an instance's rock; the side is a plain wall of the same kit.
- Windows that look into open air stay as they are.

## Validation

tests/test_open_air.py (named by the review of 2026-12-24); a look at the inn 3926 in Fornost after the bake.

Capture rooms: 3926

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

## Request (the user, 24 Dec 2026)

The user, with a picture of the inn 3926 in Fornost: "SOmething I noticed / The window are quite nice, nut often face in the direction of a wall, other building or in the instance into the rock (haven't seen this one myself lately)". Measured by House kit on the baked world: 1011 sides carry a windowed wall-kit piece; 205 lie between two rooms with the other room roofed, 30 more stand against a roofed room with no way; windows of the planned houses (tools/house_lab, kit_crown, plot houses) are not in that count. Wanted: one rule, a window stands only where there is open air before it; otherwise a plain wall of the same kit.

## Independent review 2026-12-24 · 33e6b4b623 · adcee3989243a1acb

- reviewer: adcee3989243a1acb
- day: 2026-12-24
- sha: 33e6b4b623
- verdict: land
- check: test_open_air.py
- source: storage/topics/feat-633/review-43/claude-1221/review-windows-1224.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
