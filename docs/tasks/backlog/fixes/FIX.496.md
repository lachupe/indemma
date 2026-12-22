---
id: "FIX.496"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-14"
---

# FIX.496 — A side drawn open (walkable gap, opening, fence gap) where the room has no exit: class over all rooms
## Goal and scope

Filed from the user's mapedit requests of 2026-11-13 (imported 2026-11-14) as one class instead of one fix per room.

Evidence: Rooms where the user found an open side with no exit, 2026-11-13 walk: MAPEDIT.624, 625, 626, 627 (117223/117224/117226 ranch and farmland), 630 (117303), 636 (117538 fence semi-blocking), 641 (117289), 656 (3478), 677 (118019), 690 (5245), 703 (5806), 622 (117122), 696 (5400 opening west).

## Acceptance

A side without an exit is closed by what its words name (or the place's usual closure); no gap, opening or walkable edge. Count of exitless sides drawn walkable before -> 0, a test for any map. Exits decide passage.

## Validation

quick_gate; the count on a preview world.

## Decisions and evidence

Cause (two rules in the side pieces pass, bake/side_pieces.py): (1) a ridge's or escarpment's side whose raised land is unwalkable over half its
length or more (side_bodies.land_closes(), LAND_CLOSES 0.5) was left to the land whole: no filler, no T0, the other half walkable (the
ranch's 117223-117226, 118019, 5245, 5806); the same exemption sat in bake/side_small.py for rooms drawn smaller than their cell. (2) T0 called
a side closed where a piece 0.5 tall stood: a knee-high line of scree, a bank's or ditch's mounds (0.6-0.8) and a ruin's rubble heaps (0.6-0.9)
read as a way through (117303's bank stretch).
Fix: side_checks.CLOSE_H 1.0 (waist high; a wall's stone counts with its stacked courses, Piece.cap); fillers stand FILL_H 1.15 at least; ruin
heaps 1.05-1.3; a land body's side the land closes in part gets T0 on the spans it leaves walkable; the small-room exemption gone. Decision
(decided by Fable, 2026-11-14): the closing height is waist high, 1.0. Not 0.8: the pieces the user saw as open were 0.6-0.9, so the taller
scree and rubble would still count and the complaint returns; not 1.2: fillers near 1.4 come close to a dry-stone wall's 1.5-1.8 and scree and
banks stop reading as scree and banks (words decide the look); 1.0 is the lowest that reads "nobody steps over this", fillers 1.15-1.3 stay
below a built wall, and it is the value measured on the whole map.
Count (bake/side_census.py open_gaps(), the same census both ways, the side pieces pass over the release land of 2026-11-14,
storage/release-keep/20261114-045303.eDd1/land, main ab74b8075): sides with no exit drawn walkable 4604 before, 0 after; T0-T9 failures 0
after. Contract: the header's `open_sides` against tests/open_sides_ratchet.json (most 0); tests/test_side_pieces.py's two FIX.496 tests.
Samples: 624, 625, 626, 630, 677, 690, 703 in the class (done, look pending the bake); 622, 627, 636, 641, 656 measure closed on the bake's
pieces before and after (needs-verification after the bake); 696 another cause (FIX.503).

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: branch fix/496-open-sides (SHA in the report to the coordinator)
Implemented: CLOSE_H, tall fillers and ruin heaps, T0 on a land body's walkable rest, the open-sides census and its header row and ratchet
Validation: quick_gate (plain) and handover_check on arch; the census above
Next action: the coordinator lands it with a release bake (the side pieces change); the user looks at the ranch 117221-117226 and 5245
Blockers / unverified: the look in play; the new fillers' look on bank, ditch and scree courses (taller mounds and stones in the gaps)

## Follow-up 2026-11-14: FIX.496b (the user's acceptance: MAPEDIT.622 "The reeds are way too sparse for that. Just use the wall", MAPEDIT.624
"north is still traversible")

The census passed sides the game shows open: see-through growth (reeds, tufts, tree trunks) counted as closing, and pieces staggered across
the band closed the shadow on the side's line. Decided by Fable, 2026-11-14: a piece closes only if tall and dense; reeds, tussock and trunks
never do; a sparse stretch beside a closing main kind is the main kind with the growth at its foot; a sparse side is closed by low wet-brush
scrub (marsh_scrub) with its growth as dressing; fillers are always a closing kind. The census (bake/side_census.py barrier()) now asks for
one barrier of closing footprints end to end (no GAP_MOST of open ground between two; deep water and exits' ways end it), and T0 fills the
course line or bridges the break. Count on main bfa93ef0c's release land, the new measure both ways: 1447 before, 0 after; T0 and T1
failures 0. Tests: tests/test_side_sparse.py. Branch fix/496-sides-really-closed.


## Acceptance 2026-11-14: done

The user's words (tools/accept.py, 2026-11-14-1809.json):

> As just seen, still broken, bug no need in this extra ticket anymore
