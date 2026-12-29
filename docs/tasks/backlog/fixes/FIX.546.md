---
id: "FIX.546"
kind: "fix"
status: "done"
priority: "P2"
area: "bake/sides"
renamed_from: []
owner: "unassigned"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "399e9cb7b0be", "verdict": "land", "check": ["test_side_compose.py"], "remaining": "bake 5 7 7c 7s, then pictures; look at 116842 east", "source": "storage/topics/bugfixing-1224b/review-independent-546b.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-546"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.546 — Green banks as default room separators between open rooms
## Goal and scope

The user, 2026-11-16 23:00 (via the coordinator): "green shit as room separator". Green earth mounds (banks, ditch and gully lips,
drawn by src/runtime/world/bank_mesh.gd) stand between open rooms where nothing in the words asks for one. A bank is laid only where
the side's words, the room's landform, the drop across the side or hill land call for one; never as a field's, road's, scrub's or
wood's default separator. Owned: bake/side_compose.py (the terrain tables, the coarse body's own fallback).

## Acceptance

- No bank, ditch or gully on a closed side from the FIELD, ROAD, BRUSH, FOREST or other-terrain table alone.
- A rule test forbids it (tests/test_side_compose.py test_no_bank_between_open_rooms_from_terrain_alone).

## Validation

Sides-only preview (no --verify) with captures; quick_gate once. NEEDS BAKE (sides).

## Decisions and evidence

Where banks came from (bake/side_compose.py candidates()): the terrain tables (FIELD bank 2 + ditch 2, ROAD bank 2 + ditch 1, BRUSH and
FOREST gully 1, OTHER_TERRAIN bank 1), every landform (crown/flank/foot/hollow, read from the words), a drop of 0.5-3 units, hill land's
fallback, and a `{"bank": 1.0}` default for a coarse body's own fine kind; a run's main kind then spreads along the run ("continued").
Before (m1115az land + FIX.544 sides): main blockers bank 1058, ditch 236, gully 229; secondaries bank 1041, ditch 284, gully 211.
Words named a bank on 61 of the bank sides.

Change (decided by the coordinator's brief, 2026-11-16): bank and ditch leave the FIELD and ROAD tables, gully the BRUSH and FOREST
ones, bank OTHER_TERRAIN; the coarse body's default is the edge's first fallback (fallbacks_of()). Kept: words, landforms, drops,
the HILLS table and hill land's fallback (the user, 2026-11-07, Greenway: hills close with the land's own slope, not rocks and bushes).
After (sides preview): main bank 790, ditch 27, gully 97; secondaries bank 800, ditch 16, gully 88.
Side effect to watch: boulder_field main blockers 353 -> 393 (run continuation onto field edges, mostly next to HILLS and MOUNTAINS
rooms); the field table's own boulder weight is unchanged (0.15).
tests/test_side_compose.py test_a_field_prefers_stone_and_ruined_walls_and_rarely_rock: its outcome line compared two seeded run picks
(a coin flip once the bank weight left); the preference is asserted on the weights, as before.

Pictures (off screen, arch): storage/tmp/ribbons/b3 (release sides) vs a3 (this branch): 10160's green lumps gone; 98882 (The Top
of the Cairn) now ridges with rocks at their foot, fitting a cairn.

## Handoff / resume

Updated: 2026-11-16 CET
Commit: branch fix/separators-marsh (on fix/ground-ribbons)
Implemented: terrain tables and default as above
Validation: test_side_compose, test_coarse_bodies, test_side_kinds; quick_gate (see the hand-over)
Next action: land with the package; look at a few fields after the bake
Blockers / unverified: whether the user's "green shit" also means the hill and landform banks (790 left); the coordinator asks the user

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> see one more ticket, still happens

## Second fix 2026-11-17 (branch fix/green-banks-546)

Cause (census on the release land of 2026-11-17 17:04, `bake.side_compose` of main): 927 main bank/ditch/gully sides, 902 secondaries.
By source of the kind: a hill landform 720 (every room of a hill object is `crown` or `flank`, ~3,950 rooms: bank weight 3 on every closed
side, 424 of them on level ground, 216 on closing drops where BankMesh draws nothing), the HILLS table 61, words 96, drops 49 (the field rule
"0.5 to 1 drop: bank 3"), plus secondary stretches of the run's pool on edges with no mound of their own (71). MAPEDIT.902 (13144 north):
the field rule (ROAD/FIELD, drop 0.94) laid the bank, and the hand's fence line (data/overlays/sides_hand.json mapedit902-disused-dock-north)
never reached the fine pass: side_compose read no hand line at all (side_kinds.json had it as fence).

Decision (decided by Fable, 2026-11-17, option B graded by drop): no mound from a landform or the HILLS table; bank/ditch/gully only from
words, a hand line or a floor step of 1 unit or more (below DROP_CLOSES). A landform speaks only where the land steps (0.5 and over: slope,
shelf, a crown's crest); a closing drop stays earth_bank/cliff_face. Deviation from Fable's literal answer, by this worker: on level hill land
the user's Greenway give-way (2026-11-07, no rocks, bushes or field walls on hills) still holds, so a level hill side takes the HILLS
table's ridge/slope (or the hill fallback, now steep_hillside, no bank) instead of the terrain's walls and boulders; a ledge needs a step.

Change (bake/side_compose.py): MOUND_KINDS removed from every candidate the words or a step do not give; LANDFORM_KINDS without mounds,
applied from LANDFORM_DROP; HILLS table without bank/gully; HILL_FALLBACKS without bank; the 0.5 field drop rule gone; a run's secondary
mound stretch only on an edge that has the mound itself; hand lines (hand_sides(), HAND_KINDS) decide the side outright (by "hand",
no stretches). Rule tests: test_no_mound_without_words_hand_or_step, test_a_hand_line_decides_the_side.

After (same land, branch code): main bank 803 -> 68, ditch 27 -> 26, gully 97 -> 76 (all from words or a step); secondaries bank 798 -> 72,
ditch 16 -> 6, gully 88 -> 39. Shifted to: steep_hillside 570 -> 654, ridge 220 -> 386, ledge 201 -> 268, boulder_field 384 -> 418,
crag 141 -> 174. 31 sides now laid by hand lines; 13144 north: fence (hand). NEEDS BAKE (sides). Not seen on a picture (no preview bakes, 2026-11-17).
Left open: a mound/bank on a slope steeper than BankMesh.STEEP is still drawn as nothing (a closed side can read open there); fewer now.

## Package m1117y red on d_soft_closed (2026-11-17 22:01) and the user's words at 22:45

The user: "The mounds were used in places where there should be an exit blocked." Checked read-only, shipped main world (m1117x bake)
against the m1117y bake (this branch plus a shader-only branch):
- Closed sides with no blocker in the plan (sides.json): 2,709 on both (local_space 2,604, kit_client 100, unstated 5), the same sides.
  Planned blocker but no piece in side_pieces.bin: 433 main, 432 branch (3 sides differ, none a former mound). d_open_no_exit: 0 and 0.
- d_soft_closed (a closed side where only soft heaps stand along a span: a side the user can walk over) 5,050 -> 4,501: bank 662 -> 65,
  gully 78 -> 62; ledge +46, ridge +32, scree +12, boulder_field +11, crevice +11 took some of their places.
So no closed side lost its blocker: the 549 sides left the class because a hard piece now stands where only a walk-over mound stood,
which is what the user asks for. The band 5000..10000 is a ratchet: its floor is the user's call (not touched here).
Rule test added: test_every_side_without_an_exit_carries_a_blocker (every terrain, landform, hill land, step).

Band (2026-11-17): the user, asked through the coordinator whether the doors census band's floor may drop to 4,000 so FIX.546 can land:
"Yes, lower to 4,000". tests/doors_census_ratchet.json d_soft_closed band 5000..10000 -> 4000..10000; the ceiling and other bands unchanged.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Still saw some,. reported one

Capture rooms: 1058, 1041, 10160

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> No earth bank shows around the pond at 1058, but the overview has a hard rectangular ring of dark trees west of the lake. It reads as a drawn room outline, the same kind of default separator the user complained about.

Look at: The dark tree rectangle west of room 1058's lake; rooms 1041 and 10160, which were not pictured.

Pictures:

## Independent review 2026-12-26 · 770d1556f330 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 770d1556f330
- verdict: hold
- check: test_side_compose.py
- remaining: other uses of the word hollow still ask for a gully on about 30 sides
- source: storage/topics/bugfixing-1224b/review-independent-546-1513.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 399e9cb7b0be · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 399e9cb7b0be
- verdict: land
- check: test_side_compose.py
- remaining: bake 5 7 7c 7s, then pictures; look at 116842 east
- source: storage/topics/bugfixing-1224b/review-independent-546b.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Seen in the new world

2026-12-26, world of nb1226, pictures storage/rented/results/tmp-bf-nobake-on-main-1226-1226-163609-247617/pics/f*.png: 21003 S, 118119 E, 106267 W, 106266 S and E, 113986 E: no green bank stands as a wall between the open rooms (woods and growth as the words give them). 116842 E: a natural earth slope beside the road, to be compared with the room's words. 111415 N and 8865 W: rock.

## Audit against git 2026-12-27

Checked against git: c3415e17a2 (fix/bugfixing-joint-1225j) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bugfixing, who can pick it up again for what is left.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
