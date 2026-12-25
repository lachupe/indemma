---
id: "FIX.903"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "ba26f6cf5f85 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.903 — Tree ways drawn as miniatures: a trunk with its door (the user: "Trunk with its door")
## Goal and scope

Tree ways drawn as miniatures (the night plan's 1891 N and 7 more). The user, 2026-12-04 (taste calls of the 12-03 night plan, relayed by the coordinator; storage/coordinator/DECISIONS.md): "Trunk with its door". The way into a tree drawn as a miniature is a tree trunk with the door at the way.

Fact and owner: the way's look at a space's way in (wayin.drawn / the portal's entrance model); owner to be named

## Acceptance

- Each way into a tree drawn as a miniature shows a trunk with its door at the way; the 8 named ways listed with their look.

## Validation

A census of the 8 ways; one look after the bake.

Named checks: a new test: test_tree_way_trunk_door.py (to be written by the fix: a way into a tree drawn as a miniature carries a trunk with its door at the way).

## Decisions and evidence

Night plan 12-03 Q2; the user's words above.

### The user's decision, 2026-12-04 (relayed by the coordinator)
How the player sees in from inside the trunk: "Trunk fades when inside (Recommended)". From outside, a tree trunk with its door; when the
character is in that room, the trunk fades as a roof does and the room inside shows. Round 4.

## Handoff / resume

Updated: 2026-12-04 (Europe)
The user, 2026-12-04, verbatim: "Trunk with its door" (night plan 12-03 Q2, option (a): a trunk with its door at the way).
Commit: none (findings only)
Implemented: nothing yet
Validation: census from edges.json.gz + mouth_seats.json (w-current bake inputs); notes <storage>/caves/wide3/FIX903.md
The 8 ways (portal look/piece `window`, entrance_model `tree`, the place display "miniature"): 1891 N, 21052 N, 21107 N, 21591 N,
98025 E, 98070 N, 110637 S, 119419 E. Cause: LocalSpaceRoot.configure()'s miniature branch never stands the front way's model, so
the bake's `entrances` piece and its 4 seated `buildings` rows (21052 N, 21107 N, 21591 N, 98070 N) are read by nobody; the other 4
are `entrance_unseated` (the cell across is the miniature's own room, or water). entrance_fronts.drawn_word() calls all 8 `front`
(piece `window` in FRONT_PIECES) though nothing of a tree is drawn.
Next action: the plan in the notes: DoorLook gives a tree miniature's way the piece `trunk` (owner wayin.look); the miniature's
root draws the bake's entrance piece round its front room, door to the way (no beside-the-miniature row: extra_fronts skips it);
drawn_word `model`; Python test on a made-up portal + Godot smoke on a made-up miniature; look after the bake.
Blockers / unverified: how a trunk wraps a miniature the player walks into (cutaway/lid) needs a look; 110637 S (cobblestone
street), 119419 E (musical garden), 98070 N (intertwined paths) may be no trees: check their words first.

## Capture

Capture rooms: 1891
Look from the north at the way into the tree.
## State 2026-12-17 (old bugs batch 19)

Still open: no `trunk` piece exists (bake/edges, bake/ways, bake/rooms), and LocalSpaceRoot's miniature branch still stands no
front model. Census of today's edges (main 5db47d5c9, edges.json.gz, portals with piece `window` and entrance_model `tree`): 7 ways,
not the 12-04 list: 21052 N (instance_bee_hollow_trunk), 21107 N (houses_treehouse), 21591 N (houses_treehouse), 98025 E
(mapedits_b_tree_trunk_giant_chamber), 98070 N (houses_treehouse), 101437 W (houses_treehouse, space:musical-garden), 110562 N
(instance_bee_hollow_trunk, space:cobblestone-street). 1891 N is no longer one; FIX.380 (2026-12-16) changed the auto display rule,
so which of the 7 are still drawn as miniatures must be counted again (tools/miniature_census.gd) before building. The models are
there (no model request needed): instance_bee_hollow_trunk, houses_treehouse, mapedits_b_tree_trunk_giant_chamber,
single_tree_hollow_old. The work is the plan above (DoorLook piece `trunk`, the miniature's root stands the entrance piece round its
front room with its door at the way and fades as a roof when inside): a feature-size job for one fresh worker, with a bake and a
look; musical-garden and cobblestone-street may be no trees (check their words first).

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the four 1891 pictures are night shots and nearly black (taken at 22:00). 1891-close and 1891-play-north dimly show a pale dead tree trunk with an opening and a light at its foot north of the path, but whether it is the trunk with its door at the way cannot be judged in this dark.
Missing view: room 1891, north side, eye height from the path toward the tree trunk and its opening, at noon

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
