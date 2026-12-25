---
id: "FIX.1750"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Found hidden plank door draws boards straps and latch while unfound stays plain"}
topic_plan: "self"
fast_check: "way_looks smoke"
deep_check: "picture of 10991 found and not found"
---

# FIX.1750 — A found hidden door of planks is a flat brown board without boards, straps or latch
## Goal and scope

Request: found while working on FIX.979 (Bugfixing session, 2026-12-25).
Outcome: a hidden door that has been found looks like any other timber door of its place; while not found nothing tells of it.

## Acceptance

- A found hidden way with a plank leaf shows the boards, straps and latch an ordinary plank door has.
- Before it is found nothing in the picture, the name on screen or the walk differs from today.

## Validation

way_looks smoke; picture of 10991 found and not found.

## Decisions and evidence

WayObject.leaf_node() passes secret_way() to WayLooks.build() (src/runtime/rooms/way_looks/way_looks.gd), which hangs any way with a secret face without plank_detail(), found or not. 118 secret ways, 120 leaves (62 on house models, 58 way-object doorways) on the baked ways of 2026-12-25; so since cde1bc38d4, on purpose. Smallest cure: draw the detail when the way is not secret or is found.
Source: storage/topics/bugfixing-1224b/979-findings.md.
