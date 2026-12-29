---
id: "FIX.2265"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Show a higher continuous waterfall from the upper river down to the pool. Keep paths, water and terrain joined."}
topic_plan: "self"
fast_check: "tests.test_hillside"
deep_check: "Inspect both approaches after bake"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
landed: "b8874723946f 2026-12-29"
landed_work: "f4a70705efa7"
review: {"reviewer": "fallsfirst and fallshigh", "model": "Codex", "day": "2026-12-29", "sha": "b8874723946f", "verdict": "land", "check": ["waterfalls_smoke"], "remaining": "Check linked falls both ways after bake, discovery of lower entrance.", "source": "storage/topics/rv-outdoor-28/fallshigh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "b8874723946f 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2265 — Give the Bruinen waterfall a high visible plunge into the lower gorge
## Goal and scope

House kit chat, 29 December 2026. “Fix the bridge above, fix the old wall use, fix missing buildings on some lanes and continuity of the long rooms, and placement of the connected rooms on long rooms sides.” “Our main goal, main goal of the whole work is to remove wall kits. So, when handling some place, replace it. Am I right, or are any issues with it?”
“Long rooms also is somewhat complicated, but solves other problems.”

Show a higher continuous waterfall from the upper river down to the pool. Keep paths, water and terrain joined.

## Acceptance

- Show a higher continuous waterfall from the upper river down to the pool. Keep paths, water and terrain joined.

## Validation

Capture rooms: 8030, 8027, 8029
Run tests.test_hillside. Inspect the installed approaches with the new bake.

## Decisions and evidence

House kit work from chat. Intake remains with Hardening. See storage/topics/rv-outdoor-28/wallsource.md and queue.
> this is not really the waterfall i expected, it should be much, much higher

## Handoff / resume

Initial implementation on fix/rv-cascade-29.

## Independent review 2026-12-29 · b8874723946f · fallsfirst and fallshigh

- reviewer: fallsfirst and fallshigh
- model: Codex
- day: 2026-12-29
- sha: b8874723946f
- verdict: land
- check: waterfalls_smoke
- remaining: Check linked falls both ways after bake, discovery of lower entrance.
- source: storage/topics/rv-outdoor-28/fallshigh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
