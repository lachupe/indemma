---
id: "FIX.1757"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"scenario": "way_models_walk_smoke: the way in at 14094 east lies at its baked opening and road and the walk goes in; 117802 east cured or its reason named"}
topic_plan: "self"
fast_check: "a rule test over every footprint front against its way's opening"
deep_check: "pictures of 14094 and 117802 from above after the bake"
implementers: ["02145e90-a40a-4b1b-9bf0-f117c511578b", "Bugfixing laptop"]
stage: "in-progress"
branch: "claude/fix-1757-1792-fronts-0f35dd"
worktree: "fix-1757-1792-fronts-0f35dd"
assignment: {"session": "02145e90-a40a-4b1b-9bf0-f117c511578b", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-1757-1792-fronts-0f35dd", "branch": "claude/fix-1757-1792-fronts-0f35dd", "started": "2026-12-26T08:29:00Z"}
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

## 117802 east

117802 east is not cured and need not be by this fix: its front is a hand placement, data/overlays/layout_hand.json facing 0.0, while the other east town and village fronts face 270. Turning it to 270 is the user's call (MAPEDIT.719); not done here. The proof of this fix is tests/test_auto_display.py test_a_settlement_drawn_as_its_model_on_a_fitted_footprint_is_centred_on_its_way, not way_models_walk_smoke, which passes with the bug. Acceptance at 14094 is visible only after a bake (3l, 6e, 6w, 8, 8s). Another village front stays 8.00 off: Lorien 21821 north, a hand placement (FIX.1783).
