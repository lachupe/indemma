---
id: "FEAT.814"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Camera tracks only the selected reported position and sends no game command", "visual": "Named edge indicators and a clear return action respect group visibility"}
topic_plan: "self"
fast_check: "Group frame and map tests with valid, missing, ambiguous and cleared mapid"
deep_check: "Replay a party split and rejoin while moving independently, then reset view"
---

# FEAT.814 — Watch a group member from their frame or map edge and return to self

## Goal and scope

User, 2026-12-27, WebCockpit comparison

> Do 2 and for groupmembers 5. members arrive with you. You can see it in "follows your" or so as well.

Watch a member via the existing frame and named minimap edge arrow. Keep game Follow, targeting and orders separate.

Existing owners — GroupState.mapid and the existing minimap lookup, GroupView visibility (ADR 0393), CameraController.

## Acceptance

- Offer watch and return to self without sending commands or redirecting player actions.
- Update on reported moves, including level changes. Respect discovery and hidden members. Stop clearly on removal, unknown or ambiguous location, disconnect or reset. Never reveal remote occupants or stale positions as live.

## Validation

Extend group_minimap_smoke, group_frames_smoke, group_manage_smoke. Run the scenario and deeper check above before closure.

## Decisions and evidence

Existing edge arrows already carry names. Reuse them. [Comparison source](https://github.com/Khazdul/webcockpit/blob/4032ca4e1eb74214618bce5b43ce81633968a09a/src/map/following.ts).

## Handoff / resume

Open for implementation. Source review only.
