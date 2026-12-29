---
id: "FIX.2239"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Root treads sit in the drawn slope from either side. Keep the route and exits intact."}
topic_plan: "self"
fast_check: "way_placement_smoke"
deep_check: "Inspect both approaches on the installed hillside"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
landed: "56f80ea80641 2026-12-29"
review: {"reviewer": "roots-first and roots-fresh", "model": "Codex", "day": "2026-12-29", "sha": "90118e9c5861", "verdict": "land", "check": ["way_placement_smoke"], "remaining": "Check 8044 pine steps rising to 8003 after bake.", "source": "storage/topics/rv-outdoor-28/roots-fresh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "56f80ea80641 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2239 — Rivendell pine trail lacks the root steps between 8044 and 8003
## Goal and scope

Request from House kit chat, 28 December 2026. “Keep going on the three outdoor stair connections in Rivendell, please. Can we still get them into tomorrow's bake?”
Outcome. Make the steep root steps between 8044 and 8003 visible on their hillside. Retain the existing exits, arrow cues and travel.
Depends on MAPEDIT.1587 for the installed hillside check. Respect ADR 0586.
Fact and owner. way.mouth in src/runtime/rooms/way_mouth.gd opening remains unchanged.

## Acceptance

- Draw roots across the trail only where the text describes root steps. No duplicate geometry or floating ends.
- Preserve all other paths and both directions of travel.

## Validation

Capture rooms: 8044, 8003
Check way_placement_smoke and inspect both approaches after bake.

## Decisions and evidence

Read data/map/rooms/008.txt. Both ends describe roots and branches as steps. The slope renders no treads. See storage/topics/rv-outdoor-28/roots.md.

## Handoff / resume

First pass on the trail dressing. No separate bake.

## Independent review 2026-12-29 · 90118e9c5861 · roots-first and roots-fresh

- reviewer: roots-first and roots-fresh
- model: Codex
- day: 2026-12-29
- sha: 90118e9c5861
- verdict: land
- check: way_placement_smoke
- remaining: Check 8044 pine steps rising to 8003 after bake.
- source: storage/topics/rv-outdoor-28/roots-fresh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
