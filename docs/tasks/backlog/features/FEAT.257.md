---
id: "FEAT.257"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.257 — Instance land: three bands per frame (own rooms, a baked 6-cell near band, a game-made far backdrop), from the frame's own words
## Goal and scope

The rule every instance frame's land follows (the user, 2026-11-12: "do a proper research - how to add good, correct, nice looking
terrain to the instances. It should not be correctly aligned with the outside world, not necessarily. It should fit its own descriptions and
position ... Simplistic, but the very next 'rooms' should look good"). Keep FEAT.231's baked frame land with four changes:
1. Three bands per frame: its own rooms, exact; a 6-cell near band, baked, good-looking and testable (frame_land.bin); a cheap game-made far
   backdrop from a small per-frame sector-intent table the bake writes. Cells 6-16 of today's margin become a plain undressed taper.
2. Every band comes from the frame's own words and readings plus hand entries, never from the world sea mask or the world's neighbouring
   cells. Land is the default; water must be claimed by a hand body or a waterfront seed.
3. Frame land gets real ground textures and water_reach-style water with flow and a shore fade.
4. The 3000-unit skirt shelf goes: the land fades along a wandering line into fog, over a sea plane and a low relief ring.

The intent of each frame EDGE SEGMENT (sea, shore, river, bank, field, forest, hill, cliff, rock) comes, in this precedence, from a per-frame
hand entry; the boundary rooms' readings (readings_place.json `waterfront`, terrain, place words); the terrain of the world rooms the frame's
exits lead to; a default by frame kind. Sea and sea cliff only from a hand entry or a waterfront reading; words propose only the mild intents.

This is the umbrella: the work is in the step tickets, in order: FEAT.257 (rule) -> 258 coast -> 259 ground classes -> 260 rivers -> 261 edge and backdrop -> 262 Moria water -> 263 dressing and re-grade. Prerequisite: fix/frame-land-cell (c0befd470, the one-cell fix).
Tickets touched: FEAT.231 (frame land), FIX.69 (Gulf of Lhun shore), FEAT.179/184 (one water, depth), FEAT.146 (instances), FEAT.221 (props
into the bake).

## Acceptance

- Each step ticket's own gate check holds (they are listed there).
- No frame land reads the world sea mask or the world map's cells next to the frame (a ratchet, FEAT.258).
- The re-grade (FEAT.263) gives no place below 3 of 5.

## Validation

The step tickets' checks; the re-capture of the same ten views in FEAT.263 closes this one.

## Decisions and evidence

Source: the instance land study `storage-notes/instance-land-2026-11-12/REPORT.md` (ThinkPad worker, 2026-11-12; design calls by Fable, user asleep), its BEFORE captures
`storage-notes/instance-land-2026-11-12/captures/<room>-play.png` and `-wide.png` (1732, 1618, 1651, 11530, 11595, 7989, 13246, 37364, 37571) and its plan-view mock-ups
`storage-notes/instance-land-2026-11-12/mockups/*.png` (sketches from frame_land.bin, mockups/mockup.py: not bakes; no heights, levels or look).

Grades of today's land (study §5, 1-5, rooms vs words / water / near band / edge): Forlond 1732 2/2/2/1, Harlond 1618/1651 2/1/1/1,
Tharbad 2-3, Rivendell 7989 2/2/2/2, Ost-in-Edhil 13246 3/1/2/1, Moria 37364/37571 2/2/1/1. Common to all: stair-stepped coasts and faces,
one flat ground colour, a visible slab edge. Census (study §1): 161 frames with land, 15 with a water body (26 bodies), 2 touching the sea
mask, 100 whose room words name scenery.
Open for the user (study, "Open"): the Grey Havens geography south of Harlond (lore: Harlindon is land; the world mask: sea; the waterfront
records outrank both once mapped); the sea levels (0.8 under quays, 0.5 under decks) are first guesses to tune in view.

## Handoff / resume

Updated: 2026-11-12 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none yet
Next action: FEAT.258 first, after fix/frame-land-cell lands
Blockers / unverified: none

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
