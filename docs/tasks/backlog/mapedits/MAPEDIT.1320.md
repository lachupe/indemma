---
id: "MAPEDIT.1320"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
covered_by: "FIX.797"
landed: "0b5f16233bb8 2026-12-19"
visual_proof: {"landed": "0b5f16233bb8 2026-12-19", "scope": "dcf6d202c6062dc656dd0c3ef993935b3e3298b8534f979cb7ea74cc44dcc61a", "cameras": [], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1320/2026-12-24-93651-play-west.png", "<keep>/finds/after-pictures/MAPEDIT.1320/2026-12-24-93651-side-west.png", "<keep>/finds/after-pictures/MAPEDIT.1320/2026-12-24-93651-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1320/2026-12-24-93651-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the room is now a low, wide stone building rather than a tall, tiny tower in the middle; the interior shows a low beamed ceiling and stone walls (93651-side-west), the overhead views show the room clear of any tower standing in the middle (93651-play-west, 93651-close), and the west wall carries a stone-framed wooden entrance door (93651-side-west)"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1320 — 93651 Inside a Small Stone Building (the sentry box on the Road to Tharbad): Stonewatch_Tower, not a timbered house

## Request

Request: the user, 2026-12-01, to the coordinator, of the options sheet for the sentry box (storage/cities-icons/93651-options.png):
"use ready model show me in acceptance". Option 2, Stonewatch_Tower (square, plain; the recommended one): no new model, no credits.
Rooms / stable keys: 93651 Inside a Small Stone Building (mume:7600984), Road to Tharbad, east of Approaching the North Gate (11214);
its cellar 93650 stays in the sewers (MAPEDIT.474).
Expected result: the sentry box stands as the installed Stonewatch_Tower (assets/town/meshy-mannish/Stonewatch_Tower.glb) over its
room, not the waves' Timbered_House it drew so far (FIX.736: the waves' model never gave way).

**The user wants to see it in acceptance after landing** (the user, 2026-12-01: "show me in acceptance").

## Edit and acceptance

Batch / shared handoff: branch fix/sentry-box-93651 with FIX.736 (the rule that lets a hand's or a rule's choice replace a
wave-written model).
Edit / owned layer entries: layout_hand rooms mume:7600984 `house_model`: Timbered_House.glb -> Stonewatch_Tower.glb, by the
hand spec tools/place_by_hand/sentry_box_93651.json (listed in its applied file, so the waves never write over it again).
Undo: drop the spec's line and re-apply; or drop the spec and run `tools/house_spaces.py --in-place` (the room then takes its
wave row's model, Ruined_Stone_Cottage).
Dependencies / unresolved choices: none. Its `position` line (MAPEDIT.474) is untouched.

## Result and handoff

Geometry acceptance: no floor or place moves; only the model over the room changes.
Focused checks / batch quick gate: place_by_hand check of the spec: its one finding is the down exit to the cellar 93650,
which MAPEDIT.474 left in the Tharbad dungeons on purpose (not this line); applied (the spec's model took the waves' place,
FIX.736); tests/test_house_model_owner.py; asset_census check 0 problems (Stonewatch_Tower is released); the branch's quick_gate.
Found refresh: not needed.
Visual acceptance: not inspected; the user asks to see it on the acceptance page after the landing bake. Needs a bake.
Status / next action / blockers: on the branch; next the coordinator's package and bake, then the acceptance page.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Yeah, you can watch out of this building, but this tower is too tall, too shallow and tiny, while standing exactly in the middle of the room, We need something not as high thicker and with obvious entrance from the west

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1320/2026-12-24-93651-play-west.png
- <keep>/finds/after-pictures/MAPEDIT.1320/2026-12-24-93651-side-west.png
- <keep>/finds/after-pictures/MAPEDIT.1320/2026-12-24-93651-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1320/2026-12-24-93651-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
