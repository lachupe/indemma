---
id: "FEAT.939"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Moria"
verification: {"scenario": "Walk the planks both ways and up the surviving stair with a supported twenty-person formation"}
topic_plan: "docs/plan/moria-junctions.md"
fast_check: "Compare room contacts, standing margins, supported span and stair endpoints"
deep_check: "Godot sweep both ways, open floor and crowd tests and five normal camera views"
implementers: ["01a2bd47-5ffd-7e30-b947-3a9dff311031", "Moria"]
stage: "in-progress"
branch: "feat/moria-chimney-fit-939"
worktree: "mume3d-moria-fit-939"
stage_note: "Integration worktree includes the four models and placement for testing."
assignment: {"session": "01a2bd47-5ffd-7e30-b947-3a9dff311031", "name": "Moria", "machine": "archalpha", "worktree": "mume3d-moria-fit-939", "branch": "feat/moria-chimney-fit-939", "started": "2027-01-01T12:51:58Z"}
---

# FEAT.939 — Moria | Walk Durin's Chimney planks and surviving stair on supported stone in the baked world
## Goal and scope

User, 1 January 2027, Moria session

> Go on, let Claude and High Worker get Durin’s Chimney ready for the next bake. Keep the angular architecture, proper stone supports. Let me see the same three views again and the stairs from both ends.
>
> What about the rest?

Install the upper plank crossing, its roads and surviving stair as one walkable part of Moria. Preserve the eight-cell offset in the plan, existing MUME directions, discovery and the broken stair below. Keep the Endless Stair separate. Follow ADR 0583 and 0589. Depends on FEAT.924 for bounded movement. FEAT.925 owns tall jambs.

Fact and owner: layout.layers, bake/layout_py/overlay_load.py:shipped.

## Acceptance

- Both approaches to the plank and the two ends of the stair are legible with the normal High camera. Visible bearings carry the angular stone and every landing meets its flight.
- The player and nineteen figures fit on the plank at standard scale without feet over air. Walk both ways around the pillar, then from 37521 up to 37813 and back with continuous support.
- Replace both bridge props together with the walkable structure. Prove the same floor holds with rooms shown and hidden. Keep adjacent exits and unrelated bridges intact.

## Validation

Compare real room contacts and occupied volumes before and after. Check stair sweep, drops, headroom and the standing floor inset at both seams. Run the existing open_floor_walk_smoke, open_floor_smoke, room_steps_smoke and crowd_smoke with the integration. Record five matched views and routes. A private trial alone cannot close this ticket.

## Decisions and evidence

Moria lead chose x 1928 for the ownership boundary to include the foot at x 1926.5. Retain the north niche in its built bay. See private knowledge study/moria-architecture-1229 at 0b3cfe48, M4 join10/seam and high10.

## Handoff / resume

Updated: 2027-01-01 CET
Commit: pending
Implemented: candidate placement and supported floor polygons in the private study
Validation: eleven offline tests. The earlier capture predates the new seam.
Next action: compare production placement and connect the stair, stone and floor data.
Blockers / unverified: open row export, real map alignment, collision and visual checks before the next shared bake.

## Note 2027-01-01

Deep chasm on the levels with the stair's pillar: feat/939-deep-chasm-0101 @ c565c765b4 (holds the whole join, feat/939-chimney-join-0101 @ 1840fe319b). Reviewed twice (HOLD each time, both must-fixes answered: a ledge test; the last collar ended under the black). Joint run on f7c17f59d6: 15 of 16 smokes passed, architecture_smoke red for two faults of ours (fixed) and two of others (house_inside.gd:64, city_ring.py:1180). Run of 9 smokes on c565c765b4 queued (job deep-chasm). To look at in the first pictures: inner corners of the cliff from 39 m down, bright slivers at the rim.

## Note 2027-01-01

User, 1 January 2027, Moria session. Go on, let Claude and High Worker finish the Chimney for the next bake. I want to see the actual stonework from the same five views and the split arch from both approaches. Make the chasm feel much deeper. Integrated on feat/moria-chimney-fit-939 @ 9eae2f104d including 411714200d. Four models, six open floors and both climbs, 151 Moria rooms moved or resized, no exits changed. 294 focused Python tests passed. No bake. Next check Godot on new rows, refresh found through designated writer, confirm both map smokes after bake. Keep placement out of any running package.

## Note 2027-01-01

Joined tip with depth: feat/939-chimney-join-0101 @ 411714200d. After the user's 'The rock on the sides of chimney chasm appears as if it has obvious storey. Layered cake' the shelves and the level wall under the rim are gone: broken blocks and clefts from the floor's edge to the black at 160 m. Two reviews of 8137707171 (code: go for the run; shape: one must-fix, the level rim wall, removed in 411714200d). 8 of 9 smokes pass; architecture_smoke red for two lines of others. The rock takes 15 ms to build. Open: the real stair's rows joined in, the walk smokes with them, the five views and the split arch for the user.

## Note 2027-01-01

Durin’s Chimney WIP feat/moria-chimney-fit-939 @e446503caf pushed. Seven High camera views including twenty posed figures: keep/moria/2026-12-30/m2/study/next/programme/m4/walk14/game/index.html. In-memory model rows on old map. 160 m visual shaft, solid capped pier, hewn stair and split arch, 8-cell drift. Pier 236 checks passed on tip; stone 7, see-through 119 and compiler passed at fb573b858c. Earlier 5248961abf landing gate FAILED (1365s), no landing request. Shared base, store and mirror issues, found refresh, fresh gate required. After bake verify chimney_shaft and model_top_walk, east darkness, cliff facets, both arch joins and crowd on actual deck. No running package change.

## Note 2027-01-01

The user, 2027-01-01, on a picture of Durins Chimney (arch from the east, old map): "On the screenshot - this IS THE CITY KIT. Dont use this sides, use what dwarf kit uses for blue mountains, use cave system. Aligh with other sessions." So the Chimney's rooms lose their old wall panels WITH the Chimney's bake, not later: 37519 37520 37521 37522 37768 37770 37771 (census of FEAT.932: 51 panels on 13 sides, 2 old arches in 37768).

## Note 2027-01-01

Part 2 (2027-01-01): feat/932-chimney-road-ends-0101 @ b7a928eaa6. 37519, 37522, 37768, 111034 take the worked-stone form; pilot list open_ends leaves 37519 west, 37522 east and 111034 west open onto the bridges. Not seen in the game; AGY review through Moria.
