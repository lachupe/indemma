---
id: "FEAT.711"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.711 — Every window opens whole at three screen sizes: a test
## Goal and scope

Request: the user, 2026-12-21: "Review all tests in the project ... Since bake does so much - does it make sense to test more in a prebake? ... Optimize, retire, find uncovered places (check bugreports from before)". Found by that review.
Outcome: one test opens every window of the game at 1280x800, 1920x1080 and in the compact layout, on a small made-up map, in the states bug reports name (fresh login, after rent, a wrapped reply), and fails on a window or button outside the screen, on overlap and on text cut off without a tooltip.
Depends on: branch tools/test-review-1221 (`tests/small_world.gd`).
Constraints: ADR 0021 (a rule, no pixel golden).

Fact and owner: none

## Acceptance

- Windows are found from the registry the game itself opens them by, so a new window is covered without an edit here.
- A planted window wider than 1280 fails, named with its size; the faults of FIX.1128, FIX.1130, FIX.1146, FIX.1153, FIX.1187 and FIX.1290, put back in a scratch copy, fail too.
- Every fault found today is fixed or has a ticket named here.
- It stays in the fast tier.

## Validation

The new smoke alone, then the quick gate. A look at any window it finds broken.

## Decisions and evidence

Corrected 2026-12-22 after the user asked: the 111 reports first named here are the whole class "interface" of the review (rent and login, stale inventory and shop, key bindings, wording and more), not windows that do not fit. Read title by title, about 15 are about fit, overlap or cut text: FIX.32, 139, 236, 243, 348, 451, 467, 721, 1128, 1130, 1146, 1147, 1153, 1264 and 1290. The larger share is a window or button that shows an old or wrong state; this test does not find those. Tests hold single windows only.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing yet
Validation: none
Next action: the user or the coordinator orders it; no worker is started from the review
Blockers / unverified: none

## Order, 2026-12-22

The user: "Window test first", to the question "Build the play-through test before the window test (FEAT.711)?" (recommended was the play-through; answered in the session "Wrapping up"). This ticket is therefore built before the play-through test, FEAT.731. It sets the order only: nothing is built in the wrap-up round of 2026-12-22.

Superseded 2026-12-26: the user replied `"2 go"` to proceeding with FEAT.731 ahead of FEAT.711.
