---
id: "FIX.2329"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Living wood follows the room descriptions without replacing cut timber, stone or open platforms."}
topic_plan: "self"
fast_check: "tests/test_elven_living_wood.py"
deep_check: "Replay actual kit selection on room frames."
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a"]
landed: "e4f46de622b8 2026-12-29"
landed_work: "a1bb949ad2fa"
review: {"reviewer": "treesreview", "model": "Codex", "day": "2026-12-29", "sha": "f3f48653e5c8", "verdict": "land", "check": ["test_elven_living_wood.py", "test_living_faces.py"], "source": "storage/topics/rv-outdoor-28/trees-review.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "e4f46de622b8 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2329 — Give Elven dwellings grown from living trees the bark and bough wall kit
## Goal and scope

User on 29 December 2026 in House kit Rivendell — “Keep going, please. Have the workers go through Lorien and the other elven places and use this kit wherever it fits the room descriptions. Keep ost-in-edhil out tho.”

## Acceptance

- A room grown from the living tree uses bark and interwoven boughs where the walls are called for.
- Retain built timber, stone, open platforms and unrelated interiors. Treat a tree prop or a tree in the room name alone as insufficient.

## Validation

Run tests/test_elven_living_wood.py. Check actual walls and unobstructed exits in the installed world.

## Decisions and evidence

Reuse the approved full and half wall models in 3cb32ec695. Retain the layout, exits and material distinctions in the room descriptions.

## Independent review 2026-12-29 · f3f48653e5c8 · treesreview

- reviewer: treesreview
- model: Codex
- day: 2026-12-29
- sha: f3f48653e5c8
- verdict: land
- check: test_elven_living_wood.py, test_living_faces.py
- source: storage/topics/rv-outdoor-28/trees-review.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
