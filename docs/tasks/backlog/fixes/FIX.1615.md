---
id: "FIX.1615"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "the four ways in look as the ticket's table"}
topic_plan: "self"
fast_check: "a unit test: a front with an arch model and no built wall is refused"
deep_check: "census over every front after the bake"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session", "Mapedits", "d6177741-1a27-41cf-b18f-e6d5bf2ea732", "me-1367-branch"]
landed: "5fe096406b2e 2026-12-24"
landed_work: "6b324ee12228"
review: {"reviewer": "wave 2b reviewer (read-only agent, wrote none of the code)", "model": "Opus 5.6", "day": "2026-12-24", "sha": "3c430cb817a3", "verdict": "land", "check": ["test_no_arch_front.py"], "remaining": "Pictures of 5426 W, 5427 E and 117006 S after the bake. 117006 S is a high palisade with gate posts but no gate leaf (MUME has no door there): open point before the ticket closes. First review held; its other faults are met.", "source": "<storage>/mapedit-batch/1223/reports/review-relook-1224.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "landed": "5fe096406b2e 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1615 — Four places' way in stands a lone arch model in the open
## Goal and scope

Request: the user, 2026-12-23: "remove the stupid archway in open, i thought we got rid of all of them". Before: "Never put a single archway anywhere. Never" (2026-12-17), "thats archway with a wall, not without it" (2026-12-18).
Found by the independent review of FIX.1610 in the bake of 2026-12-23 12:31: place fronts (bake/planes/building_fronts.py, entrance_fronts.py) stand an arch model as a place's way in without asking for wall. Four do, with no wall piece on their side. The readings (data/overlays/readings_instances.json) say what each way in is:

| Way in | Model now | What the words say | Outcome |
|---|---|---|---|
| 117802 east, camp in the rolling hills | urgent_stone_arch_mannish, 8 tall | "A path leads to the east": path, open, no frame | the path alone, no model |
| 18265 west, Fording the Isen | p1_gate_arch | cobbled ford at the water's edge, no frame | the ford's way alone, no model |
| 117006 south, gates of a ruined farm | single_arch_stone_mossy | "a high wooden fence enclosing the farm, with a wooden gate" | wooden gate in a high wooden fence, no stone arch |
| 116934 north, gates of a ruined castle | entrance_stone_archway | "its archway collapsed and walls ivy-clad" | broken wall both sides, no whole arch alone |

Rule: a front never stands an arch model without built wall on both sides; a way in read as an open path with no frame stands no gate.
Not here: Tharbad's gate tower 11543 (FIX.1563), the field gate frame at 18516 north.
Constraints: ADR 0427.

## Acceptance

- The four ways in look as the table says.
- No place front in the bake stands an arch model without built wall on both sides (census test over every front).

## Validation

A failing unit test first for the front rule, then the census after the bake.
Capture rooms: 117802, 18265, 117006, 116934

## Independent review 2026-12-24 · 3c430cb817a3 · wave 2b reviewer (read-only agent, wrote none of the code)

- reviewer: wave 2b reviewer (read-only agent, wrote none of the code)
- model: Opus 5.6
- day: 2026-12-24
- sha: 3c430cb817a3
- verdict: land
- check: test_no_arch_front.py
- remaining: Pictures of 5426 W, 5427 E and 117006 S after the bake. 117006 S is a high palisade with gate posts but no gate leaf (MUME has no door there): open point before the ticket closes. First review held; its other faults are met.
- source: <storage>/mapedit-batch/1223/reports/review-relook-1224.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
