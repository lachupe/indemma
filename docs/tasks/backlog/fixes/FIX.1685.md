---
id: "FIX.1685"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
requests: ["e8986ee3e6ebad9677b2d2dc78442b82"]
track: "House kit"
landed: "cb74d7fc4874 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1685 — 93651 Inside a Small Stone Building: terrain draws through the floor
## Goal and scope

Request: the user, 2026-12-25 00:18Z, in the game at 93651 Inside a Small Stone Building: "terrain is drawing through the ground".
Outcome: no land shows inside a drawn held room's floor; the land is cut by the room's own rectangle once its floor draws. Game code only, no bake. Frames' land (InstanceSurround, FrameLand.floors_of) already cuts by the room's rectangle and levels to its floor; unchanged.
Depends on: none.
Constraints: facts row land.owned_cells (held rooms: the land keeps their cells until their floor draws; GroundTextures.left_to_land() is the one decider).

Fact and owner: land.owned_cells, bake/land_inputs/land_inputs.py:owned_image (bake); the game's cut: WorldTerrain.floor_cuts.

## Acceptance

- From the user's camera (orbit 0, 0.8, size 21), at eye height west, and from outside, the floor of 93651 is whole cobbles with no dirt, grass or dark strip.
- Every held world room whose floor draws is in the land's cut list by its own rectangle; a room the land draws, or whose floor does not draw, is not.
- Entering Bree and the Prancing Pony adds no cut-list change (no held world room there).

## Validation

Fast tests: held_floor_land_smoke (red with the cure taken out, run tmp-sentry-1685-red-1225-024903-2912561; land_idle_smoke checks the call in follow_way_holes and, since the last commit, that a changed layout alone rebuilds the floor cuts; before it the early return of follow_way_holes ignored the layout, now the layout's identity and version are in that key too), built_floor_smoke, floors_smoke, land_holes_smoke, land_idle_smoke, instance_surround_smoke, architecture_smoke, scripts_compile_smoke: 8 of 8 on 7d2d0e097e (run fix-sentry-floor-1685-1225-1225-053118-200026), test_fact_owners (run locally on arch, OK; the rented run 051433 never ran it, a rented smoke list takes smokes only).
Pictures on the baked world rooms.json.gz 3882821fc0f0: base 93b368f368 (tmp-sentry-1685-base-1225-025402-2978387) against the tip (fix-sentry-floor-1685-1225-1225-051438-140554). The probe (tools/floor_layers_probe.gd and tools/floor_layers.py, 203 lines of evidence tooling the cure does not need) was held by the commits 0bfbcbb985 and e08dd500df and is removed in the commit after 7d2d0e097e; its first form is also on the branch tmp/sentry-pbase.

## Decisions and evidence

Cause, proved by the probe at the base tip (run tmp-sentry-pbase-1225-033946-3469605): the texel of 93651 is owned by the land (owned byte 255, so the shader does not sink it by 0.3), held, floor drawn, mask [0,0,0,0] (a 10 by 8 room in a 16 by 16 cell covers no whole mask texel). The land as drawn minus the floor as drawn, over the room from two views (197 samples): within 0.02 at 112, below by more than 0.1 over the river bed at 76, above at none. So the land under the west two thirds lies exactly at the floor's height, coplanar, and the held mask leaves it; the dirt wedge and the dark strip are that land winning the depth tie. Earlier statements in the message of the commit d65d82854e (not c41e5d2681) and in the ticket notes that river banks stood above the slab, and that the land is drawn 0.3 under, were wrong and are replaced by this.
Cure: WorldTerrain.floor_cuts cuts each held room whose floor draws (GroundTextures.left_to_land, the mask's own decider) by its rectangle through the land's cut list, keyed by the drawn floors and the layout, stored with the ways' cuts and pushed once.
Cost: the held list of the world has 16 rooms (3 near x 82); Bree and the Prancing Pony hold none drawn (probe counts: floors cut list 0, no extra set in either run). Rebuild only when the drawn set or the layout changes.
Seen, not explained: a small dark triangle at the foot of the south wall, west end, in the pictures with the cure (not in the base; now FIX.1697); a round door ring west of the sentry in one picture of the first cure run only (FIX.1683), absent in the later two runs of the same camera, so it is a loading moment and not the cut. Grass tufts through the floors (17823, 93651 west wall) were not found in the top-down probe pictures (now FIX.1699); sky gaps in the north wall are FIX.1698.

## Handoff / resume

Updated: 2026-12-25 UTC
Commit: 0836a79168 on fix/sentry-floor-1685-1225 (cure 00757e0cc9, layout key and probe removal cb74d7fc48)
Implemented: the cut, its decider, its key, the tests, the facts row and the decision page.
Validation: 8 of 8 smokes, test_fact_owners, pictures above.
Next action: review.
Blockers / unverified: the dark triangle at the south wall foot; grass tufts through the floors; instance rooms not measured.

## Request picture

- request e8986ee3e6ebad9677b2d2dc78442b82, 2026-12-25T00:18:44Z, room 93651 Inside a Small Stone Building
- the user: "terrain is drawing through the ground"
- picture: `<keep>/finds/request-pictures/MAPEDIT.1534.webp`

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
