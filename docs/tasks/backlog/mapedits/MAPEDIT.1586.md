---
id: "MAPEDIT.1586"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Walk the entrance to observatory via a return landing. Inspect each floor and the view through to the courtyard"}
topic_plan: "self"
fast_check: "kit_stair_smoke"
deep_check: "elven_lids_map_smoke and game views"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
landed: "c1ebf983118a 2026-12-29"
landed_work: "c1ebf983118a"
review: {"reviewer": "railcheck and northfresh", "model": "Codex", "day": "2026-12-28", "sha": "c1ebf983118a", "verdict": "land", "check": ["way_placement_smoke"], "remaining": "Inspect both approaches, open centre and arch after package bake", "source": "storage/topics/elven-stairs-28/hallfirst.md and hallfresh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "c1ebf983118a 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1586 — Rivendell — plan the entrance, stair hall and observatory around a shared landing

## Request

Request: I'd plan staricases in, as in actual buildings. Play around with the layout to place them, make sure they have their say in the architecture
Rooms / stable keys: Entrance 8037, Stairway 8050, Observatory 8058
Expected result: Two flights turning on the same broad landing, maintaining the view towards the courtyard and access to terrace, white arch and carpeted hall.

## Acceptance

- Plan both flights at room scale, compare a west and north turn, account for the existing supports. Ensure both ends of each flight align.
- Keep the exits, room positions and the passage across the entrance.

## Validation

Capture rooms: 8037, 8050, 8058 after the next bake. See storage/topics/elven-stairs-28/hall.png for options.

## Edit and acceptance

Authoring frame: space:rivendell-2. Change only vertical way placements via tools/place_by_hand.py. Undo by removing these placements. No sides or room centre changes.

## Independent review 2026-12-28 · c1ebf983118a · railcheck and northfresh

- reviewer: railcheck and northfresh
- model: Codex
- day: 2026-12-28
- sha: c1ebf983118a
- verdict: land
- check: way_placement_smoke
- remaining: Inspect both approaches, open centre and arch after package bake
- source: storage/topics/elven-stairs-28/hallfirst.md and hallfresh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
