---
id: "FIX.619"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FIX.619 — Fall rooms are air: no walls, no land at the height they are jumped from (Durin's summit)
## Goal and scope

The user, 2026-11-22, at Upon the Peak of Zirakzigil 38005 (MAPEDIT.752): "the 2 first screenshots of the durins tower show exactly 2 things that are broken. There should be NO fence anywhere on this image, not near the tower especially. And there are high mountain edges, right in the northern room. Which is supposed to have great overview and be very much like preikestollen (not that much of a drop, but pretty much the same structure). Its a platform on the mountain with cliffs dropping down west, north and east. Not some bulky edges first."

A fall is air: no wall, fence, kit or place run on it, no land held near the height it is jumped from. The room it is left from ends in a clean cliff on that side. Owned paths: `bake/fall_cliff.py`, `bake/falls.py` (`is_fall`), `bake/side_compose.py`, `tools/massifs.py`.

## Cause

Not a regression of walls-2, walls-3 or FIX.616: the land's side pass never handled falls.

- Walls: `side_frames.over_drop()` (FIX.418, 2026-11-09) keeps pieces off a deathtrap's sides in frames only. The land's `side_compose.compose()` had no such rule. The words of 38006-8 ("the surrounding lands") also made them a "built place", which drew the seeded fence and dry-stone run, and 38005:south's enclosure joined it.
- Land: FIX.493's drop is 12-14 units (`fall_depths`), and a massif room is skipped by the word cliffs. What stood past the three sides was a shelf at 176-182, 8-14 under the floor, 12 units wide. The cell itself kept a rim of 177 to 194 in the stand area, which `flat` does not reach.

The first version's jagged platform (trial of 2026-11-22, 15:45): the massif pass laid the drop cleanly (snapshot `planes.massifs`), then the join's hand horn LH.H2, seated on 38005, raised the land round it again. The horn's keep held the falls' `core` rects, so they stayed low as square notches in a raised collar. A fall has no plate: the core was never land for the tiles, only this keep.

## The rule

A fall = MMapper's DEATHTRAP flag and `SpaceRulesMap.death_kind()` == fall, read from the same word list (`data/vocab/room_words.json`) by `bake/falls.py is_fall()`.

- A side whose every face is a fall gets reason `fall_air`, nothing laid. A side shared with a standing room stays that room's.
- A fall is never a built place.
- A way whose two neighbouring sides are both drops runs no enclosure (38005:south).
- A fall's cell takes no land from a late raise: `fall_cliff.air_cells()` is kept from the hand's summits and horns, for every fall. heights.json keeps the fall's floor and core: where the figure is, not land to hold. A fall has no land cover of its own (`cover_stage.map_rooms`).
- After the horns, `fall_cliff.cut_again()` cuts a massif room's drops once more, so no raise survives past its line; the points it lowers leave the horn's held set.
- A massif room's step into a fall: land past the line at least 30 under the plateau, falling on, easing back to its own 40-56 units out; it only lowers. A `flat` massif room is level to its lines.

## Census (2026-11-22 map)

70 deathtraps, 32 falls: Canyon 6584, 6587, 119702, 119703; Falling... 7831; Falling down a Cliff 8141; Into the Depths 8146; A Valley FAR down 8547; Certain Death 8584, 109782, 109783; Abrupt Ending 8676; Off the Tower-roof 11585, 11587, 11588; Airy Descent 13321, 13323; Some VERY Sharp Rocks 14534; Bottom of a Crevice 15252; At the Bottom of the Cliff 15272, 15273; The Chasm of Moria 34445, 34446; Above the Clouds 38006, 38007, 38008; Ravine Walls 109082; Lethal Stakes 112391; A Very Dangerous Slope 112511; Impassable Mountain 119692, 119696; Misty Mountains 119695. All were read; every one is a death by falling.

Left out, unchanged: 28 deathtraps with no name or text; not falls by their words: Scalding Steam 5821, End of the Corridor 11720, Captured Geyser 13343, Silhouettes on the Trail 60814, Deadly Mud 105441, Den of Spiders 112322. Ambiguous (they mention falling, the rule reads fire or water first, or nothing): Roaring Waterfall 7136, Under the Waterfall 8468, In the Heart of the Red Eye 38168, A Churning Maelstrom of Water 119698.

Offline side plan on the 14:49 trial land: 83 sides become `fall_air`; 31 other sides change: 38005:south, which loses its run, and sides in the runs that held a removed side, whose seeded runs are renumbered, so their course kind can change (e.g. 13538 east, forest edge to bramble).

## The game

`GroundHeight.stand_height()` reads the fall's `floor` in heights.json, which this change keeps (190 for 38006-8), and the client never draws a deathtrap. A character stepping in stands at the summit's height in open air past the edge, with the DEATHTRAP post at the side. No client change.

## Acceptance

- 38005: no fence, wall or boulders anywhere; flat snow at 190 to the west, north and east lines; sheer cliffs from those lines; the tower on the south.
- The other 31 falls have no course or kit of their own; the rooms beside them keep their closed sides.

## Validation

Unit tests of the rule: `tests/test_side_compose.py`, `tests/test_massifs.py`. Per-file tests pass. NOT proven by a bake: the land was only tried offline, `fall_cliff.land()` on the trial's final heights (592 points lowered, at most 33.8, none raised). The trial bake must show the summit from the play and wide views. If a level shelf at about 155 reads as a bulky edge, the dial is `fall_cliff.DROP` and `SLOPE`.

## Links

MAPEDIT.752.

Pipeline 2026-12-01 (ticket cleanup): branch fix/fall-rooms gone (2026-12-01); back to the open pool.

## Handoff / resume

Closed/marked by the wide round 2026-12-03: bake/side_compose.py:63,830 'fall_air' rule; bake/fall_cliff.py:27 in_air(); bake-visible. Status needs-verification.


## Question for the user

Landed and never pictured: is it right when you look in the game? (The user, 2026-12-16: "put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it".)

## Acceptance 2026-12-17: done

The user's words (tools/accept.py, 2026-12-17-2319b-answers.json):

> agree (board answer 75103c846c82, 23:19)
