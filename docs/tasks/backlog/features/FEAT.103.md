---
id: "FEAT.103"
kind: "feature"
status: "done"
priority: "P2"
area: "ways"
legacy_id: "FEAT.103"
owner: "unassigned"
closed: "2026-11-02"
---

# FEAT.103 — Ways up and down: a look under each piece, not ladders everywhere
## Goal and scope

The user, 2026-10-22: "a few types of ladders and not bad procedural stairs all over the mountains ... recognisable, but it
feels overused. Sometimes a climb, sometimes a rope, sometimes just the stairs -- anything else? Can we expand on this?" Study and
proposal: [WAYS-VARIETY.md](../../mountains/WAYS-VARIETY.md), approved with one correction: "Zigzag was supposed to be walkable"
(the ledge zigzag is a walked look, not a climb; it is walked today, GroundWays.walked(), and stays so).

About 87% of the ways over the ground (mountains 89%) are drawn as a timber ladder with treads and a stone slab, though the rooms'
words name a rope, ladder or chain at 2% of them. Keep `RoomWays.KINDS` and the pieces (path, steps, ladder, ledge) as the gameplay
contract (walked or climbed, the clip, footprints); add a **look** under each piece, chosen by the hand, then the pair's words,
then the place (natural rock or built), then a seeded pick on the pair.

Round 1 (procedural, no new models):
- climbed (a ladder piece) in natural rock: handholds in the face by default; a rope fixed on iron pins where the words say a rope;
  iron rungs where they say a chain or pitons; the timber ladder where they say a ladder or rungs, and in built places;
- walked steps in natural rock: rock-cut treads (today's) or boulder steps (words: boulders, rock to rock, clamber; else a seeded
  pick on the pair);
- the census and a contract test of the looks.

Later rounds: root steps, log ladders, mossy flights, chain models, culture defaults (dwarven, elven, orcish, hobbit, mannish).

## Acceptance

- In mountain areas no single look draws more than half the ways over the ground unless the words ask for it.
- A climbed piece never gets a walked look and the reverse; ladder, rope and iron looks only where the words name them or the
  place is built.
- One pair draws the same look from either end and across loads.
- Captures before and after in the Misty Mountains and one other mountain area.

## Validation

Desktop: tests/way_looks_smoke.gd, ways_on_ground_smoke, ways_ends_smoke, way_placement_smoke; tools/quick_gate.sh; off-screen
captures.

## Decisions and evidence

- Licences (2026-10-24): round 1 draws everything procedurally. For later rounds: Kenney Nature Kit, Modular Cave Kit (CC0),
  Quaternius Stylized Nature MegaKit (CC0), the Meshy community stairs, Rustic Timber and Stone and Arcane Workshop kits (CC0, per
  the user) are free to use; emaceart's EA03_* pieces ("Slavic World Free", EmacEArt Asset License) are left out.
- The ledges ship already (data/world world.json `ledges`: 28 of 43 planned, 15 left to ladders): the study's step 1 is done.

- Round 1 (2026-10-24, feat/ways-variety): GroundWays.look_of() sets way["look"] and way["look_by"] from the pair's whole text
  (RoomLayout.pair_text()), then a seed per pair (GroundWays.seeded(), stirred: Godot's string hash of "k#3" and "k#4" differ by
  one, so two draws of a pair were alike). Climbs: ladder (words: ladder, rungs), iron rungs (pitons, iron pegs, a chain not of hills),
  rope (rope words; on a sheer face 40 % seeded), crack (crack, crevice, fissure, chimney; 30 % seeded on other faces), scramble
  (scramble, clamber, boulders on a face up to 3.5; 50 % seeded on low faces), else handholds. Steps: cut (carved, hewn steps;
  55 % seeded) or boulders (boulders, rock to rock; 45 % seeded). In a built place (GroundWayBuilder.natural_room()) a climb is
  the timber ladder and steps the plain treads, whatever the words. Drawn by GroundWayBuilder (holds_on, crack_on, scramble_on,
  rope_on, iron_on, boulder_steps), all procedural; the piece and its climbing clip are unchanged.
- Census (tools/ways_census.gd --looks, desktop storage/tmp/ways102/census.log): 741 ways over the ground. Before, about 87 %
  timber ladders; now rope 20 %, holds 19 %, cut 18 %, crack 17 %, boulders 11 %, stones 6 %, ledge 4 %, scramble 3 %, ladder 1 %,
  iron 0.3 %. Mountains (348): crack 22 %, rope 22 %, holds 20 %, cut 10 %, boulders 9 %. No area over 50 % for one look (the
  Misty Mountains' largest, holds, 29 %).
- Captures (main against the branch, storage/tmp/ways102/w-*.jpg, z-*.jpg): the first round's looks were lost on the faces at play
  distance (thin rope, small holds); the second, chunkier, reads: a knotted rope with resting ledges (101723), rusty iron rungs
  (8256), a cleft up the cliff (118258), broken boulder steps down a gully (118258).

- The user's look (2026-10-24, on the round-1 captures): "this is already an improvement"; "some extra polishing would not
  hurt. There are strange stone blocks visible sometimes?" Round 2: find the stone blocks (likely the boulder, stones or cut
  steps looks standing apart from the face or floating) and polish; landed as round 1 meanwhile.

- The user (2026-10-25, Misty Mountains): "This exits down, they lack some texture." The pieces' materials, not their
  shapes: FIX.272 (branch fix/way-pieces-material) draws every way piece through WayMaterial in the land's rock, gravel or
  timber grain. Independent of round 2's shapes; the two touch ground_way_builder.gd in different functions.

## Handoff / resume

Updated: 2026-10-24
Commit: feat/ways-variety c7080e895 (origin/main merged)
Implemented: round 1 (above): the looks, the census's --looks, tests/way_looks_smoke.gd
Validation: tools/quick_gate.sh --auto way_looks_smoke ways_on_ground_smoke ways_ends_smoke way_placement_smoke at c7080e895:
137 of 137 (graphics_settings_smoke red in the gate run as the fresh texture_variants pack was not imported yet; after
./run.sh --import it passes, 159 checks); python 8 modules; way_looks_smoke 20 checks
Next action: round 2: the stray stone blocks the user saw, then polish
Blockers / unverified: one argument added on GroundWayBuilder.build() in src/runtime/rooms/map_room_view.gd (claimed by perf/frame-detail);
the scramble and handholds looks not captured close; the laptop's frame time not measured (a few hundred more triangles a way)
Proposed TODO / changelog text: FEAT.103: the ways up and down vary: handholds, clefts, scrambles, fixed ropes and iron rungs up the
faces, cut or boulder steps, chosen by the rooms' words and a seed per pair; timber ladders where the words say a ladder or in built
places (from about 87 % of the ways over the ground to 1 %).
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): needs-verification; landed (TS-8), look left

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
