---
id: "FEAT.104"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
legacy_id: "FEAT.104"
owner: "unassigned"
---

# FEAT.104 — World scale underground: scale classes for caves, mines and halls, the walk unchanged (the outdoor landscape scale was replaced on 2026-11-16 by FEAT.291-300)
## Goal and scope

The user, 2026-10-23: "We have indoor rooms, we have outdoor rooms. We have indoor moria rooms, which are sometimes
small and sometimes wild huge. This suggests, we need a different scale of the things in different places. Instances,
indoors, smaller caves -> one scale. Outdoors, mountains, rivers, plains -> second scale. Huge caves, immense chasms ->
may be something inbetween. ... It is also likely that we use the indoors scale everywhere right now. ... We dont have to
draw full size model everywhere, sometimes a kind of colorful pointer might be enough. I would like to reach the state
"this world is beautiful and natural" though."

Analysis: docs/tasks/archive/world-scale/SCALE.md (facts with file:line, the mismatch, gameplay needs, three designs, the
recommendation, the scale reading, work packages WP-S1..S7) and img/ (captures). Proposed: design C in steps - the walk
stays at figure scale (cell 16, figure 1.7, minimap unchanged); outdoors a landscape at land scale beyond the near ring
(town symbols sized to the land, landmark pointers); underground scale classes (tight / chamber / hall / great) shown by
ceiling height, darkness, fog and dressing, never by cell width; one per-room `scale_class` reading.

## Acceptance

- Nothing that closes a way is lower than about 4.5 units (2.5 figures), or else it is land (WP-S1; also FEAT.91's rule).
- A town seen from outside reads bigger than a farm shed; Fornost against the hills reads as a city.
- Moria's Great Hall and a small alcove read differently (ceiling, darkness, dressing), the cells unchanged.
- No change to the grid, the walk, the minimap.

## Validation

Captures before/after (the folder's img/ set: bree-outside, fornost-gates, moria-great-hall, moria-alcove, small-cave,
hollin-road, weathertop-trail); a laptop walk (docs/tasks/natural-separators/PERF-CONTEXT.md). Not started. NO SLOT.

## Decisions and evidence

- Facts (SCALE.md): one scale everywhere (cell 16 units, grid.gd:12; storey 4.6, grid.gd:14; figure 1.7,
  entity_view.gd:22); a cell is ~1.58 km of land (102 pairs of named places), so land units are ~99 m; peaks ~310 units:
  mountains 6-10x steeper than true and 10-17x too small next to the figure; walking 0.33 s a cell. TownModel already
  draws towns at map scale (Bree in 16 units, houses 1.25 high, town_model.gd:15-34) - smaller than the figure. Barrier
  rocks 1.0-2.3 and hedges 1.2-1.9: hip to head high, so they read as walkable. data/world/readings/ceilings.json
  proposes ceilings for 709 rooms; nothing loads it.
- The user, 2026-10-23: "if we will read scale from descriptions automagically, this will help us understand what is
  an instance and what is not." So the scale reading also flags Instance candidates: rooms on outdoor terrain whose
  evidence says chamber or tight (an interior described inside a landscape cell), and Instances whose rooms read as land.
- The user, 2026-10-23, on the diagrams: "This sounds great ... this does sound like correct way to go." Questions it
  raised, and the answers that bind the design:
  - "how will you manage to draw a fence when zoomed in and when zoomed out? Same fence, should be border of the
    room." -> One world, one grid: positions never change between the scales, only how a thing is drawn. A fence is a
    fact of the edge (FEAT.91 package 11's one record per edge), drawn from that one record: near, the fence model at
    walk scale on the wandering line; further, a simplified strip; far, a field-boundary line painted into the land
    (like fields seen from a plane), exaggerated in width so it still shows. Chosen by screen size (level of detail),
    always on the same line.
  - "some props are more important than the rest - mostly the lootable items, real items on the floor." -> Props get
    a priority: items on the floor, mobs, players, doors and exits are never dropped; near they are full models, far
    they become markers (a glint, an icon) on their room; decorative props drop out first with distance.
- Prototype 2026-10-23: branch poc/outdoor-ruler 0e887136a (not for landing; switch MUME_SCALE_POC, src/world/scale_poc.gd).
  Towns seen as one model grown to a cell (Fornost reads as a walled city), pennant pointers on towns/villages/towers,
  small props faded beyond 40 units. Result: Fornost and the pennants show; Bree, Tharbad, the Havens are drawn from
  their rooms (already walk scale) and barely change; the near-ring fade is not visible; a regression at Fornost's gate
  (the grown model overhangs the camera). Gate 6 of 6. Captures: storage/tmp/outdoor-ruler/sheet3.png. Lesson: the
  ruler alone changes little outdoors; the visible gap is on the land (FEAT.91: cliffs, barriers, banks).
- The user on the prototype: "I dont like the flag and not yet sure I understand the effects, let me try it later."
  The pennant is rejected as drawn; pointers need another look before any build. The user tries the branch later.
- Affects FEAT.91: the height rule is the acceptance of its packages 4, 10, 11; earth scarps (7) at least a storey;
  chasm depth (5) by class. Package order unchanged.

## Order against the house kit (2026-12-17)

The user, 2026-12-17: "Possibly, align with the house kit topic? May be some of the tickets only make sense afterwards?"
AFTER KIT. The underground scale classes size halls whose walls, columns and doorways the house kit's dwarven stage
(FEAT.633 stage 12) will draw. Sizing them before that stage would fit them to pieces that are going away. Start once
that stage has landed.

## Handoff / resume

Updated: 2026-10-23 CEST
Commit: docs only (branch docs/natural-separators)
Implemented: analysis only
Validation: none (no code)
Next action: the user's decision on the design; then WP-S1 (the height rule) with FEAT.91's packages
Blockers / unverified: the counts of the scale classes are guesses (about 500 tight, 600 hall, 150 great)
Proposed TODO / changelog text: none yet

### 2026-11-16: outdoor part replaced

The outdoor part of this record (two layers, town symbols sized to the land, landmark pointers, WP-S2, S5, S6) is replaced
by the distance dial and the landscape camera: docs/tasks/distance-dial/ (map.md; FEAT.291-300). The underground part
(scale classes for halls and caverns, WP-S3, S4) stands and is not covered there.
