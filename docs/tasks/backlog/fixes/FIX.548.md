---
id: "FIX.548"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "dab29d520c54 2026-12-02"
stage: "user"
stage_note: "forced to the user without verifier pictures by the user, 2026-12-02: \"Please, force this.\" (the tickets waiting for a screenshot)"
---

# FIX.548 — Laid cave mouths that look wrong: boxy mound alone on flat land, liner standing proud, boulder in the opening, see-through shell (118575, 118877, 13045, 880, 5300)
## Goal and scope

Laid cave mouths (bake/mouth_land.py seats, bake/mouth_frames.py frames) that read wrong in the screenshot check of m1115bb
(the coordinator, 2026-11-17; pictures arch ~/mume/storage/ticket-shots/1117-m1115bb/extra/, play, playE, wide per room):

- 118575 S: play camera inside the mountain; playE: a dark liner plugged by boulders under a flat slab with a pale box end; no readable opening.
- 118877 E: a lone orange rock mound on flat grass with a square grey liner standing proud of it: a portal box.
- 13045 S: a boxy straight-sided earth mound alone on a plain; the hole sits high in a square notch with the mound's body in front.
- 880 S: a square pale recess with a flat grey slab face and only a thin dark crack.
- 5300 S: in hillside rock, but a big grey boulder sits in the opening; from the south the rock mass is a hollow, partly see-through shell.

Owned: bake/mouth_land.py (the raise and the pocket), bake/mouth_frames.py (the frame), src/runtime/rooms/cave_mouth.gd.

## Acceptance

- No laid mouth's raise stands as a lone boxy mound on flat land: on open flat land the ground rises as a natural hill round the
  mouth, or the mouth is the small closed rock (the user's entrance ladder).
- No frame or liner stands proud of the land it is set into (tools/entrance_report.py --census: stands proud 0, raised alone 0).

## Validation

tools/entrance_report.py --census on a preview bake; off-screen captures of the five rooms (play, playE, frontS); entrances_smoke.

## Decisions and evidence

- Census (tools/entrance_report.py --census, fix/mouth-backing): "raised alone" = the footprint rises 2.5 or more while the land past
  the side round it (20 units, outside the footprint) has a median under 1.5 and a 75th percentile under 3.0. Release world
  (43121626b, before the graded seat choice 7805b80ef): raised alone 50 of 214 laid; preview of fix/mouth-backing (with 7805b80ef):
  49. Of the 14 seats the graded choice moved, raised alone before: 118877 E, 119109 N, 120333 W, 13045 S, 585 W, 880 S; after: the
  same less 119109 N. The graded choice moved 10 of the 14 seats 1 to 3 units toward the room (118877 E 3.7 -> 1.7, 13045 S 0 -> -1
  and 4 along, 880 S -1.6 -> -2.0); it made no new lone mound; whether the nearer seat shows more of the mound's boxy front is unverified.
- The frame half (proud liners, 118877's tall cleft over a 4.6 face) is fixed on fix/mouth-backing (frames under the land round the
  pocket: stands proud 92 -> 7 map-wide); the lone mound, the boulder in 5300's opening and its hollow shell are the raise's.

- Census on the shipped world (main 7205e5f87, 2026-11-28, fix/mouth-pipeline): of the named rooms 13045 S and 880 S are now
  `unlaid` "raised alone on flat land" (the small closed rock: the ladder's last rung, no mound); 118877 E and 5300 S are sunk bare
  openings, backed (land behind 1.8 / 1.9 over a 1.2 top), not raised alone; 118575 S is backed (land behind 9.7) but caught by no class:
  its reading says "a tunnel whose iron gate ... is demolished", the edge's door look is iron (iron_gate, bars), and the frame was shut by
  the rock slab (mouth_frames.leaf_piece() read only the reading's leaf, empty there): the "liner plugged by boulders".
  5300 S's "boulder in the opening" is its HIDDEN door's leaf (the edge's door: "a boulder in the cave's own arch"), the door rule, not
  the mouth pipeline; its see-through shell is bake/cave_shell (another ticket). 5706 W is FIX.555's (listed apart).
- Raised alone 12 on the shipped world: 3 are crawl openings (11011 S, 12361 N, 13137 N), which alone_on_flat() spared outright though
  11011 S's body rose 7.2 (mouth_land.json raised_most); 1 is a bank (11152 S, never asked). The others the bake kept for relief
  behind the side on the land before the lay; the census could not tell, because a mouth's `laid` footprint holds only its pocket and
  face (11011 S: 42 footprint points, 124 raised), so its own body read as relief (hence behind=False).
- Rules (fix/mouth-pipeline): (1) a crawl opening is spared only while its raise stays under ALONE_RAISE (2.5 over the floor, now one
  home in mouth_relief.py); (2) the land stage records each mouth's whole raise (mouth_seats.json `raised`), and the census asks the
  bake's own flat_round() (round and relief behind) outside footprint and raise; (3) the leaf piece follows the reading's leaf, else the
  way's own door look (iron door look: the iron door, mouth_frames.iron_door()); census class "shut by a rock slab, its door iron".

## Handoff / resume

Updated: 2026-11-28 CET
Commit: fix/mouth-pipeline (see the branch tip)
Implemented: the three rules above; census classes "raised alone" (bake's rule on `raised`) and "shut by a rock slab, its door iron"
Validation: unit tests (test_mouth_relief, test_mouth_frames, mouth/entrance suites) green on arch; census on the shipped world:
  raised alone 12, stands proud 7, shut by a rock slab with an iron door 1 (118575 S). No dry run of the lay: the mouths are laid inside
  the join on the land before them, which the shipped world no longer holds (no bakes or previews); the leaf rule moves 118575 S's slab to
  the iron door by construction (1 -> 0); the crawl rule unlays at most the 3 crawl mounds where their round is flat.
Next action: land with a bake (mouth stage and frames change); census on the landed world (raised alone then judged on `raised`); the
  five pictures (play, playE, frontS). Left: stands proud 7 (one flank open beside a natural arch at a corner, 14033 E's dwarven portal
  proud 3.7: the frame choice), 11152 S's bank mound, FIX.555 (option 1 or 2 not decided).
Blockers / unverified: pictures; whether the kept raises read as set into relief (now measurable by the census after the bake)

## Verification 2026-11-28: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Mixed. 13045 S: the boxy earth mound is gone, and a small rock with a low hole now sits among trees (13045-play-south). 118575 S: a readable mouth with an iron grate in the mountain face (118575-play-south), though its frame is still built from flat-topped angular blocks (118575-play-north). 118877 E is still a portal box: a square liner with straight plank-like sides and a flat sill stands proud on flat ground, with no mound or rock to set it into (118877-play-south, 118877-close, MAPEDIT.1258/118877-side-east). 880 and 5300 have no pictures.

Look at: 118877 east mouth: the square liner standing proud on flat land (MAPEDIT.1258/118877-side-east); 118575's blocky frame from the north

Pictures:
- <storage>/tmp/shots-s1128c/FIX.548/118575-play-north.png
- <storage>/tmp/shots-s1128c/FIX.548/118575-play-south.png
- <storage>/tmp/shots-s1128c/FIX.548/118575-overview.png
- <storage>/tmp/shots-s1128c/FIX.548/118575-close.png
- <storage>/tmp/shots-s1128c/FIX.548/118877-play-north.png
- <storage>/tmp/shots-s1128c/FIX.548/118877-play-south.png
- <storage>/tmp/shots-s1128c/FIX.548/118877-overview.png
- <storage>/tmp/shots-s1128c/FIX.548/118877-close.png
- <storage>/tmp/shots-s1128c/FIX.548/13045-play-north.png
- <storage>/tmp/shots-s1128c/FIX.548/13045-play-south.png
- <storage>/tmp/shots-s1128c/FIX.548/13045-overview.png
- <storage>/tmp/shots-s1128c/FIX.548/13045-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Mouth pipeline landed (1e0eca0a0, 8e8854fe3, a3cc54b43, c4a07aadf); verification 2026-11-28 (e15a03106) mixed/failed: 118877 E still a square liner proud on flat ground, 118575's frame still blocky. Owner: caves (cave mouths). Table: docs/tasks/triage-stale-1130.md.

## Note 2026-12-02 (FEAT.305's worker, fix/mouth-hills-305)

- 13045 S and 880 S (unlaid "raised alone on flat land", the small closed rock) are hillside ways: with FEAT.305's knoll on
  (HILLS_ON_FLAT) they are laid into a small rounded knoll (13045 S 4.6 x 16 x 12, 880 S 5.4 x 18 x 16; FEAT.305's record).
- 118877 E is laid by the bake as a bare opening (its land not "alone on flat land"); the knoll does not touch it. Its portal box is
  the bare opening's look: left open (FEAT.305's record asks whether a hillside way on such low land takes the knoll instead).
- 118575's blocky frame (p1_natural_rock_arch) is the frame model's own shape, not changed here.

## Fable 2026-12-02: hillside ways on land too low for a bare opening (Fable's decision, not the user's)

> 2026-12-02, Fable (user away): a way the reading sets into a hillside (mouth_relief.hillside()) takes FEAT.305's knoll wherever its
> land is too low for a bare opening, decided before the bare lay, one definition in mouth_relief.py shared with the census. 118877 E:
> knoll 5.3 x 14 x 12 in place of the proud square liner. Only hillside ways; other bare openings unchanged, counted. Same branch and
> trial as FEAT.305, 118877 E in the pictures; fallback if it still reads boxy or massive: the small closed rock. Liner-only restyle
> refused (a frame set into nothing fails FIX.548's acceptance).

Built on fix/mouth-hills-305 (2026-12-02): "too low" is mouth_relief.low_for_bare() (no relief_behind() in the band the mouth faces:
FLAT_LAND's 75th percentile 3.0, over the bare opening's top 2.7), asked by lay_all() before any lay (hill_first(): hillside, not shut, no
hand's site, no water room, no crawl opening) and by tools/entrance_report.py --census (low_of(), outside the laid footprint and raise).
Map-wide count on main's shipped world (925d2c9e6), ways that change:
- bare opening -> knoll (this rule): 7 (106051 W, 106433 W, 118877 E, 2034 S, 2547 N, 7285 E, 99965 E); other bare openings on land
  too low, unchanged and counted: 4 (116953 W, 120256 E, 6057 N, 7972 N).
- small closed rock -> knoll (HILLS_ON_FLAT): up to 29 hillside ways now unlaid "raised alone on flat land" (among them 13045 S, 880 S),
  and up to 5 "would tear the land" (12836 S lays; 114131 W, 118212 N, 119025 W, 8301 N untried read-only).
- Total up to 41 (over 25: picture a sample besides 118877 E, 880 S, 13045 S, 12836 S).
118877 E read-only (its own bare mound taken down to the land round it, an estimate of the land before it): bare 3.1 x 18 x 16 -> knoll
5.3 x 14 x 14, front at the floor; a neighbour's cone holds the knoll's front 4 units at 4.6 (a short level shelf beside the opening:
watch for it in the pictures).

## Knoll rejected by pictures 2026-12-02; Fable's fallback taken

The trial pictures (<storage>/caves/mouth-305/sheet.png; the Coordinator and the verifier agree): 880 S, 1967 S, 21624 N, 111814 E and
111412 W came out as big trapezoid blocks (straight sloped flanks, a flat planar face, hard edges, larger than the old mound): the
user's "still too massive" and against "nothing natural on a straight line". 118877 E read better than the proud square liner but still
as a terraced box cut. The BEFORE pictures of the small closed rock read well (a rounded rock with a dark mouth among grass).
Fallback as Fable decided ("if it still reads boxy or massive, fall back to the small closed rock, never liner styling"), on
fix/mouth-hills-305: HILLS_ON_FLAT = False again (knoll_lift() stays behind it); a hillside way on land too low for a bare opening
(mouth_relief.hill_first(): the one definition low_for_bare(), shared with the census) is `unlaid` "raised alone on flat land", the
small closed rock, before any bare opening is tried: 118877 E and the 6 others the census lists (106051 W, 106433 W, 2034 S, 2547 N,
7285 E, 99965 E). The 4 other low bare openings stay as they are (counted). Rule test:
tests/test_mouth_relief.py HillsOff.test_a_hillside_way_on_land_too_low_for_a_bare_opening_is_the_closed_rock.

## Re-picture 2026-12-02: 106051 W (fixed on fix/mouth-hills-305)

The re-picture (<storage>/caves/mouth-305b/sheet.png): 118877 E, 2034 S and 7285 E pass (the small closed rock reads natural). 106051 W
failed: a big free-standing rock arch, the forest seen straight through it, no rock behind, no dark mouth. Not the knob: the hand's
`model` for the place (MAPEDIT.1049, Rock_Entrance_Free_Dark, the free rock's own file) drawn raw by PortalIcon.build_model() over the
footprint, at the footprint's size and without its row's turn and dark; before, the laid bare opening's mound hid it. At the source: a
cave's hand model that is a mouth model (MouthFrame.mouth_model(): a row of mouth_frames.json or free_mouths.json) is never drawn raw;
the cave is drawn as its mouth (CaveMouth.build_cave(): the laid frame, or the small closed rock, the same model at its own size, where
no pocket is laid). Other hand models (115363 E's rockspire) stand as before. Rule check: tests/cave_mouths_smoke.gd
hand_mouth_model_is_a_mouth().

## Re-picture 2026-12-02 (305c): 106051 W, the hand's own model and the dark rectangle

- The rock drawn was the generic closed rock: the knob takes rock_entrance_free, whose file IS MAPEDIT.1049's Rock_Entrance_Free_Dark,
  but tinted to the region's rock (own_material) and at the knob's small size, so it read light grey and generic. The user accepted
  their model on 2026-11-20 ("nice. could be a bit smaller"). Now a hand's mouth model is that place's knob (CaveMouth.knob_frame()
  `hand`, the icon's HAND_MOUTH): in its own colours (MouthFrame OWN_COLOUR), at its own size at most within KNOB_FREE (7.5 x 5.2,
  about half the footprint it stood raw over), turned and seated as any knob, its closed back behind its opening.
- The dark flat rectangle with straight edges before the rock: the space's footprint ground (LocalSpaceRoot.build_ground()), a flat
  plate the old bare opening's mound had covered. A cave's way in lays none now (LocalSpaceRoot.lays_footprint_ground(): its mouth
  stands in the world's land; a miniature keeps its ground). Read from the code, not from a capture: the re-picture confirms it.
- Rule checks: tests/cave_mouths_smoke.gd hand_mouth_model_is_a_mouth() (the hand's model kept, own colours, own size at most; a cave
  lays no footprint ground).

## Re-picture 2026-12-02 (305d): the strip before 106051 W's rock

The rock passes (the hand's Rock_Entrance_Free_Dark, own colours, smaller, facing the room). The flat dark-green strip with straight
edges stayed: not the footprint ground. A headless probe on main's world (the opening still laid there) found no flat mesh near the
mouth but the terrain's rings; the 305d orbit shows a low grassy bank along the room's west side line: the side bake's green "mound"
piece (the words "a steep overgrown slope"), laid on the way's own face once the mouth was unlaid (side_small.under_mouth() held only a
laid mouth's face). At the source: side_small.mouth_knobs_of() (mouth_seats.json `unlaid`, any reason but the water's) and
under_mouth(knobs): the way's own face of a closed rock lays no side pieces, as a laid mouth's (133 ways on main's world). Rule test:
tests/test_mouth_relief.py KnobSide. NOT CONFIRMED until the re-picture: the trial's side_pieces.bin is not on the test machine.
