# 0616 — Old building systems are exceptions on a list that only shrinks to zero
Status: accepted
Date: 2026-12-31   Decided by: the user (the exceptions and their end at zero); the coordinating session (what counts as old, the order)
Tags: houses, walls, roofs, kits   Tickets: FIX.1292, FIX.2246

## Evidence
The user, 2026-12-31, on a whole house whose plan the game refuses and which then showed the complete older house: "If the
game refuses? When? Why? Why old anyway? Why even support old?" Then: "Make old an exception. Only in the allowed places.
Where they stand right now, and run the list of exceptions to zero".

## Context
Twelve houses are drawn from one plan inside and outside (`house.whole_house`). Every other building still has parts from
older systems, and those also stood ready behind a plan that failed. The record of old roofs and doors knew no walls.

## Decision
**What counts as old:**

- Walls hung side by side by the side kit, whatever the pieces are: town walls and street fronts, house walls, old stone,
  orc works, tents, dwarven halls, hewn rock, cave rock, earth, smooth rock.
- The older roof lids and the hobbit hills.
- Houses, towers and small rooms built in code as the outside of a place.

**The list.** `data/house_kit/old_kit_exceptions.json` names every room drawn old today, by number, with its group and
kinds. `tools/old_kit.py` makes it from the baked world. Kinds marked `stays` (such as crypts, tents, tree homes, hives and
dugouts) are on it too, marked apart. Hedges, fences, field walls, ruins, rocks and palisades on open land are no buildings;
`left_out` names their pieces.

**The gate.** Two tests of the landing check hold it: `tests/test_old_kit_list.py` and `tests/old_kit_smoke.gd`. The first fails when a room is drawn old and not listed, and when a listed room is no longer drawn old. The
command takes rooms off and refuses to add one. A listed room may change from one wall kind to another, not gain a new class
of old drawing.

**In the game.** An old drawer asks the list. A room that is not listed gets nothing from it, and an error names the room. A
house with a plan has no old version behind it: a refused plan is an error and a failing test, never the older house.

**The order to zero:** houses; inns, temples and towers; cities; villages; forts; the built halls underground. Then the old
code is deleted.

## Why
A fallback hides the fault it covers, and an old system that anything may use never ends.

## Consequences
Whoever adds a building gives it a plan or a whole model. A bake that would make a new room come out old fails the test until
that room has one. Natural caves and hewn rock are on the list, but the order above names only built halls: how the natural
rock leaves the list is still to be decided. The plain block with an old lid over a hole between houses
(`src/runtime/world/vacated_mass.gd`) belongs to no room, so the list does not count it: it goes with the last old roofs.

## Sources
FIX.1292; FIX.2246; `tests/test_old_kit_list.py`; `tests/old_kit_smoke.gd`; `docs/current/house-parts.md`.
