---
id: "MAPEDIT.1595"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Align the two bridge halves and both landings with the actual exits. Keep the deck continuous through its turn, with no freestanding wall."}
topic_plan: "self"
fast_check: "bridge_arch_smoke"
deep_check: "Inspect both approaches after bake"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
landed: "e972a80287d0 2026-12-29"
landed_work: "f4a70705efa7"
review: {"reviewer": "fallsfirst and fallshigh", "model": "Codex", "day": "2026-12-29", "sha": "b8874723946f", "verdict": "land", "check": ["bridge_arch_smoke"], "remaining": "Check high garden curve, joints and both flights after bake.", "source": "storage/topics/rv-outdoor-28/fallshigh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "e972a80287d0 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1595 — Join the two northern high bridge rooms into one turning white span

## Goal and scope

House kit chat, 29 December 2026. “Fix the bridge above, fix the old wall use, fix missing buildings on some lanes and continuity of the long rooms, and placement of the connected rooms on long rooms sides.” “Our main goal, main goal of the whole work is to remove wall kits. So, when handling some place, replace it. Am I right, or are any issues with it?”
“Long rooms also is somewhat complicated, but solves other problems.”

Align the two bridge halves and both landings with the actual exits. Keep the deck continuous through its turn, with no freestanding wall.

## Acceptance

- Align the two bridge halves and both landings with the actual exits. Keep the deck continuous through its turn, with no freestanding wall.

## Validation

Capture rooms: 105228, 105229
Run bridge_arch_smoke. Inspect the installed approaches with the new bake.

## Decisions and evidence

House kit work from chat. Intake remains with Hardening. See storage/topics/rv-outdoor-28/wallsource.md and queue.
> does not look good or correct
> and then the bridge leads in this room. Realign, relayout
> well, this is one bridge, it is apparently in the 2 rooms between exits up and down and it is curved. like S or smething

## Handoff / resume

Initial implementation on fix/rv-highspan-29.

## Independent review 2026-12-29 · b8874723946f · fallsfirst and fallshigh

- reviewer: fallsfirst and fallshigh
- model: Codex
- day: 2026-12-29
- sha: b8874723946f
- verdict: land
- check: bridge_arch_smoke
- remaining: Check high garden curve, joints and both flights after bake.
- source: storage/topics/rv-outdoor-28/fallshigh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
