---
id: "MAPEDIT.1599"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Restore the west threshold from 104131 to 119764. Avoid the rejected rock hill, stray world model and any overlaps. Keep the chamber hewn, the balcony white, and preserve the original exits."}
topic_plan: "self"
fast_check: "way_placement_smoke"
deep_check: "Inspect both approaches after bake"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
landed: "9d8052d6de3e 2026-12-29"
landed_work: "f4a70705efa7"
review: {"reviewer": "fallsfirst and pinehigh", "model": "Codex", "day": "2026-12-29", "sha": "f4a70705efa7", "verdict": "land", "check": ["way_placement_smoke"], "remaining": "Verify white outside, hewn interior and door sidedness, no stray world model beside Bridge Overlook.", "source": "storage/topics/rv-outdoor-28/pinehigh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "9d8052d6de3e 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1599 — Reconnect the Chamber of Secrets at the Bridge Overlook

## Goal and scope

House kit chat, 29 December 2026. “Fix the bridge above, fix the old wall use, fix missing buildings on some lanes and continuity of the long rooms, and placement of the connected rooms on long rooms sides.” “Our main goal, main goal of the whole work is to remove wall kits. So, when handling some place, replace it. Am I right, or are any issues with it?”
“Long rooms also is somewhat complicated, but solves other problems.”

Restore the west threshold from 104131 to 119764. Avoid the rejected rock hill, stray world model and any overlaps. Keep the chamber hewn, the balcony white, and preserve the original exits.

## Acceptance

- Restore the west threshold from 104131 to 119764. Avoid the rejected rock hill, stray world model and any overlaps. Keep the chamber hewn, the balcony white, and preserve the original exits.

## Validation

Capture rooms: 104131, 119764
Run way_placement_smoke. Inspect the installed approaches with the new bake.

## Decisions and evidence

House kit work from chat. Intake remains with Hardening. See storage/topics/rv-outdoor-28/wallsource.md and queue.


## Handoff / resume

Initial implementation on fix/rv-overlook-29.

## Independent review 2026-12-29 · f4a70705efa7 · fallsfirst and pinehigh

- reviewer: fallsfirst and pinehigh
- model: Codex
- day: 2026-12-29
- sha: f4a70705efa7
- verdict: land
- check: way_placement_smoke
- remaining: Verify white outside, hewn interior and door sidedness, no stray world model beside Bridge Overlook.
- source: storage/topics/rv-outdoor-28/pinehigh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
