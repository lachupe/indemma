---
id: "FIX.1757"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "way_models_walk_smoke: the way in at 14094 east lies at its baked opening and road and the walk goes in; 117802 east cured or its reason named"}
topic_plan: "self"
fast_check: "a rule test over every footprint front against its way's opening"
deep_check: "pictures of 14094 and 117802 from above after the bake"
---

# FIX.1757 — The village model at 14094 east stands on the room's corner, 8 units beside its road
## Goal and scope

Request: found by the review of FIX.1748 (Bugfixing session, 2026-12-26).
Outcome: the village stands with its entrance at the way that leads into it, and the road meets it there.

## Acceptance

- The way in at 14094 east lies at the baked opening and its road; the figure walks along the road into the village.
- 117802 east (a camp, 6.35 aside, the walk ends 8.6 before it) is looked at with it: cured, or its reason named.

## Validation

way_models_walk_smoke; a picture of 14094 and 117802 from above after the bake.

## Decisions and evidence

The model covers two cells, so the middle of its box is the room's corner. Do not bend the walk to the model instead (FIX.1748): the opening and the road are right.
Source: storage/topics/bugfixing-1224b/review-independent-1748.md.
