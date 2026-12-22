---
id: "FIX.495"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-14"
---

# FIX.495 — Bridge ends blocked by terrain: 118738 Weathered Narrow Bridge floats in a ravine, its north and south exits run into rock walls
## Goal and scope

The user, 2026-11-13 ~23:20, at 118738 Weathered Narrow Bridge (a flat, rail-less, time-worn stone bridge over a deep rocky ravine; exits north and south): "Terrain around the bridge needs some fixing. The exits S and N off the bridge are blocked."

Seen: a short flat deck hangs in the ravine; at both ends the land is a steep rock wall well above the deck, so walking north or south runs into rock. Panel lists "bridge" both under Drawn and Missing.

Possibly from today's ridges landing 4cdc28f26 (crest faces; "deck ends meet their banks") or FIX.481/FIX.480; check git log first. Rule: exits decide passage.

## Acceptance

- Class: a bridge room's exit ends meet walkable ground at the deck's level (or a ramp/stair the way gets): no rock face, crest face or cliff across a bridge's exit side.
- 118738: the ravine walls fall away below the deck; the north and south rooms' ground meets the deck ends.
- The bridge spans the ravine end to end (no short floating slab).
- Count: bridge exit sides blocked by a face or a height step above walking reach, before -> 0; a test for any map.

## Validation

quick_gate; the count on a preview world; capture only when the user asks.

## Decisions and evidence

User screenshot 2026-11-13 evening. Related: FIX.491 (bridges drawn twice), FIX.493 (deathtraps), ridges package r2.

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: branch fix/491-495-bridges (ThinkPad fix worker)
Cause (probe tools/bridge_ends_probe.gd on arch, release world): 118738 is half a cell wide by hand (MAPEDIT.142), so drawn at scale 0.71; its deck, kept to its shape like any prop (LocalSpaceRoot.unstretch_by()), was drawn 11.31 of 16 long: a slab 2.3 short of each side, the ravine's lips 1.2 and 2.2 over the walk at its ends. Class: a deck in a room whose scale differs from its length along the crossing: 7 of 142 deck rooms (3474, 11526, 13293, 96671, 105229, 116924, 118738; 46 more with ways on both axes).
Implemented: (1) a deck (bridge, drawbridge, bridge_cross) is drawn the room's whole length along its crossing (DeckShape.turned(), tests/deck_length_smoke.gd): 7 -> 0; 118738 now 16.00 long. (2) bake: a gorge's rim under a deck lies no higher than the deck within 4.5 units of its line (bake/canyon_planes.py DECK_STRIP, tests/test_canyon_walls.py), so the walls top out at the deck where it crosses. (3) the card's "bridge" Missing on 118738 was the water.crossing row checked against water: a crossing that is a bridge is now checked against the bridge (room_record.py).
Remaining after (1), before the bake of (2): one end meets land within 0.4 and falling; the other still has land +0.84 at the deck's end, +1.9 a unit past and +2.9 four units past (the bank room's ground rising over the deck's level; the probe does not name which of 118737 / 118739). Whether (2) clears it needs the bake; if that bank room's floor itself stands over the deck, the next step is the deck's height against its bank rooms' floors (the layout/height bake), a ticket of its own.
Next action: land with the surface bake; rerun tools/bridge_ends_probe.gd --rooms=118738 on the baked world.
Blockers / unverified: (2) not baked (no preview bakes in this job).

## Acceptance 2026-11-14: done

The user's words (tools/accept.py, 2026-11-14-1809.json):

> Bridge is fixed, but we need a better model for the bridge, plesase file this as an extra improvement ticket or so

Model request: `prop:bridge-narrow-weathered-stone` (new, P2; FEAT.282) in docs/model-requests.md (2026-11-15)
