---
id: "FIX.2457"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Hause Kit Worker"
verification: {"visual": "Both raised spans and supports remain visible from 105221 and 105224 at eye level without hiding the player in cutaway views."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "raised_deck_smoke"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "9b90297ea0", "verdict": "land", "check": ["raised_deck_smoke"], "source": "<storage>/reviews-1230/review-2457-raised-decks.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
implementers: ["6f05406a-8f1e-50de-9ca7-a08a71901553", "Hause Kit Worker"]
stage: "handed-over"
branch: "fix/2457-raised-decks-1231@ac892437033c583090b0ee1d6345976a3c669697"
worktree: "mume3d-raised-decks-2457"
stage_note: "Approved by the House kit lead for joint integration with MAPEDIT.1801 via bc410bdf; no separate landing gate or captures. Open: the garden views from below, seen in a picture (105221 and 105224 in first person); script ready, not run: storage/topics/raised-decks-2457/shots.sh."
assignment: {"session": "6f05406a-8f1e-50de-9ca7-a08a71901553", "name": "Hause Kit Worker", "machine": "archalpha", "worktree": "mume3d-raised-decks-2457", "branch": "fix/2457-raised-decks-1231@ac892437033c583090b0ee1d6345976a3c669697", "started": "2026-12-31T07:21:11Z"}
---

# FIX.2457 — Rivendell crossing disappears when viewed from the High Garden
## Goal and scope

The user asked “The bridge hangs in the air, what is below”. While checking MAPEDIT.1801, High Worker found that looking up from the High Garden loses the crossing. The same symptom was reported on main before the redesign. Compare the same camera at both revisions. Check MapWindow.levels_drawn, deck ownership, filtering and visibility before deciding the cause.

## Acceptance

- From 105221 and 105224, see the connected 105228 and 105229 spans and their supports where in view. Check ascents, descents and camera changes.
- Keep the player visible in cutaway views. Keep unrelated floors, secret rooms and interiors concealed. Check an ordinary building and a bridge over water as controls.
- Avoid room IDs in the fix and avoid globally drawing every upper storey.

## Validation

Compare MAPEDIT.1801 frames 04–06 and 17 on 9bf286db2f and the main garden view. Prove the cause with a failing test, inspect view selection and room counts, and repeat the lower approach with the resolved crossing.

## Capture rooms

Capture rooms: 105221, 105224

## Cause measured, patch ready for review

Not MapWindow.levels_drawn: 105228 and 105229 have the storey cell of the rooms under them (z 0). Both are lifted rooms of the miniature Northern Entrance (RoomLifts.subs 1, floor +4.60; 105221 and 105224 have 0), and StoreyRead.drawn_with leaves out every sub above the body's in MapWindow.refresh and look_far. Census of the pack: 39 rooms have a deck_over; only these two pairs stand on different subs. Patch, fix/2457-raised-decks-1231 @ 6d656f5c1f4dd9454d71ce3f81ef5656f15c1b66: StoreyRead.raised_deck, read by MapWindow.on_drawn_storey in the EYES view only. Test raised_deck_smoke; its first commit 2eb09e08d8 has the test without the rule and must be red. No Godot run yet.

## Independent review 2026-12-31 · 6d656f5c1f · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 6d656f5c1f
- verdict: land
- check: raised_deck_smoke
- source: <storage>/reviews-1230/review-2457-raised-decks.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 9b90297ea0 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 9b90297ea0
- verdict: land
- check: raised_deck_smoke
- source: <storage>/reviews-1230/review-2457-raised-decks.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Paired test run

Red with map_window.gd before the fix: raised_deck_smoke fails with 12 checks, all of them the deck seen from under it through the eyes. Green at 9b90297ea0: 8 of 8 (raised_deck, under_bridge, elven_lids_map, bank_storey, storeys_below, side_one_drawer, architecture, scripts_compile). An undiscovered deck stays hidden; the eyes add open decks alone; MAP and THIRD add nothing. No picture yet; the landing gate has not run.
