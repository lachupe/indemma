---
id: "MAPEDIT.1635"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Move mansion and arch 16 m west and south per Southwest.png. Keep gate, existing routes and playable bends, fill new home sites, straighten southern wall."}
topic_plan: "self"
fast_check: "Compare solved layout, water and route geometry"
deep_check: "Inspect full approaches after package bake"
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "Tharbad reshaping"]
landed: "28809f97aee1 2026-12-29"
landed_work: "6cdd932d4bfd"
review: {"reviewer": "secondlook-codex", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "69b71ea75bcd", "verdict": "land", "check": ["test_hand_face_lines.py", "test_town_room_parts.py", "test_tharbad_details.py"], "remaining": "Post-bake inspection. Shadows west facades and bent approaches, guard hut, arch and yard, lettering, regenerated miniature.", "source": "storage/topics/tharbad-29/south-review2.md", "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "landed": "28809f97aee1 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1635 — Tharbad mansion southwest and straight south wall

## Request

“May be the whole chieftains block should be more west south? And the south wall then straight?” Approved 29 December 2026, “Ok, lets go with this concept!”

## Acceptance

- Move mansion and arch 16 m west and south per Southwest.png. Keep gate, existing routes and playable bends, fill new home sites, straighten southern wall.

## Validation

Capture rooms: 11507 11508 11509 11510 11511 11512 11513 11517 11518 11519 11520 11521

Inspect both approaches and all turns after bake. Compare the approved drawing and solved rectangles in storage/topics/tharbad-29. Undo by reverting this follow-up.

## Independent review 2026-12-29 · 69b71ea75bcd · secondlook-codex

- reviewer: secondlook-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 69b71ea75bcd
- verdict: land
- check: test_hand_face_lines.py, test_town_room_parts.py, test_tharbad_details.py
- remaining: Post-bake inspection. Shadows west facades and bent approaches, guard hut, arch and yard, lettering, regenerated miniature.
- source: storage/topics/tharbad-29/south-review2.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
