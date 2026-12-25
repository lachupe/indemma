---
id: "FEAT.104"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.104"
owner: "unassigned"
verification: {"visual": "Great Hall reads larger than Small Alcove without changing walk scale", "scenario": "Joined halls stay continuous and hidden doors separate scale classes"}
topic_plan: "self"
fast_check: "Compare scale evidence for 34276 and 38018 and run tests/test_readings_ceilings.py"
deep_check: "After dwarven kit run tests/ceiling_halls_smoke.gd and compare matched views"
implementers: ["01a292b2-0eca-72e1-9cbb-d44fd12c82a0", "Caves"]
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted caves list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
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

Underground only, [goal 2](../../../plan/goals.md#the-unfinished-topics-goal-2). FEAT.91 retains the barrier rule. The distance dial owns outdoor scale.

- WP-S3 can proceed independently as a report. Classify tight, chamber, hall and great from room evidence. Show the source and uncertainty for every proposed class, separate unknowns and report counts. Respect explicit author choices. Check ceiling readings and joined halls before applying weaker terrain or word cues. A high ceiling alone cannot decide floor area. Avoid a second ceiling authority.
- Moria's A Great Hall (34276) must read larger than Small Alcove (38018) across their shared door. Their hidden doorway must not propagate the hall class into the alcove. Compare an ordinary tunnel, a connected hall and a chasm as controls.
- WP-S4 waits for the in-game dwarven kit. Use the existing ceiling and hall joins, darkness and dressing to express scale. Preserve explicit heights, open passages, sight lines, cell width, figure size, walk and minimap. No new geometry or fog defaults during WP-S3.

## Validation

Check the evidence report for the Moria pair, ambiguous rooms and hand overrides with the existing ceiling reading tests. After the kit lands run tests/ceiling_halls_smoke.gd and compare matched walk-height views and travel across the pair, a joined hall and a tight cave.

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
2026-12-21 refinement per user request. FEAT.633 lists dwarven work in lab slice 10. The dependency is the landed in-game family, not a lab slice number. Only sizing and visual integration depend on it.

## Handoff / resume

The outdoor part was superseded on 2026-11-16 by FEAT.291–300. The old analysis predates the loaded ceiling overlay. Reuse tools/readings_ceilings.py and src/runtime/rooms/room_ceiling.gd. Next produce the WP-S3 evidence report before choosing runtime storage. DeepSeek audit in <storage>/topics/FEAT.104-1221.txt. No scale changes shipped.

## Capture

Capture rooms: 34276, 38018

## 2026-12-21 win2200 follow-up

WP-S3 on feat/underground-scale-104 @ a55434eebd. The report uses the seed, recorded sky, ceiling groups and stated or implied place readings. It proposes 764 tight, 1313 chamber, 681 hall and 290 great. It keeps 2656 unresolved apart, including 73 with ceiling information alone. High uncertainty includes 1445 proposals. No runtime edits. Moria 34276 hall, 38018 tight, 34280 chamber, 34062 hall and 34445 great. Seven focused tests passed. Reproduce with python3 tools/underground_scale.py --out PATH. Local report at <storage>/topics/scale104-underground-1221.json. WP-S4 waits for the in-game dwarven kit.

## 2026-12-21 landing

WP-S3 landed at d25ecaf928 including 2668e912ae. The remaining in-game scale and comparison work waits for the dwarven family in the game from House Kit. No user confirmation required for the report.

## House Kit handover, 2026-12-21

The user requested “Pass it to the house kit.” House Kit owns WP-S4 and verification. The in-game dwarven kit is the remaining dependency. Classification landed in d25ecaf928 with the path fix in 3120a324d0. Use the report above for comparison, keeping uncertain rooms separate. Compare 34276 and 38018 at matched zoom, check joined halls and hidden doors, and preserve walking distances.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted caves list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
