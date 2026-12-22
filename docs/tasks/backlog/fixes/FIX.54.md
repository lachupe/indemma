---
id: "FIX.54"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.54"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2202-2224"
closed: "2026-11-02"
---

# FIX.54 A side with no exit left open onto the next room: the Small Library (1697) has no west wall

## Current triage

Map-wide stray exit opening fixed; 39 wrong open sides to zero; unmapped and real door openings deliberately stay open. Current visual acceptance unverified.

Evidence: ["TODO.md:2202", "tests/town_sides_smoke.gd"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2202–2224

- **FIX.54 A side with no exit left open onto the next room: the Small Library (1697) has no west wall** (F H · U H ·
  I H · C M) *the user, 2026-10-03: "a repeated issue all over the map"; they ask whether to make the room smaller*.
  1697 (44,-85) has one exit, east to 1637, and its words say "The only exit is to the east"; west of it is Starlight
  Square (1679, 43,-85), with no way between them, yet that side is drawn open. Likely cause, not yet confirmed: both
  rooms are CITY with no sun flag, so both count as open air (FIX.50), and the side between two open town rooms is left
  without a wall, as if they were one stretch of street. Fix it in general, not here alone:
  - first count headless, over the whole map, the sides with no exit that face a drawn neighbour and get no wall, by
    the kind of the two rooms (indoor/indoor, indoor/open, open/open) and by area;
  - a side with no exit always gets a closing piece: a wall for an indoor room, a house front, fence or low wall
    between two open town rooms; open only where both rooms are open land with no town between them;
  - shrinking the room's rectangle (the user's idea) where its neighbour needs the space, leaving a strip for the
    wall, is the fallback where the two rooms overlap.
  Once A1 is fed in (FIX.50) the library becomes a roofed room and gets its walls that way; this item is for what
  stays open. Read with FIX.38 (Fornost's empty side, a Discovery-mode cause) and 1.19.
  **Fixed 2026-10-03** (P3; headless, not seen on screen). The cause was not the sky: both rooms close the side as
  stone, but Starlight Square's way east leads to 1636, two cells off, past the library, and that stray way opened
  the side from the square's copy (MapPresentation.boundary() let any own exit override the neighbour's wall). The
  window shows one copy of a shared side, the lower id's (MapWindow.update_owners()), so the square's open copy won.
  Now `MapPresentation.stray_way()`: a way with no door that leads to none of the rooms across, with neither room
  leading into the other and one of them a town's or a building's, does not open the side; both copies are the
  closed side. Counted over town sides between rooms with no way into each other (2,301 on adra.xml): 39 shown
  open before (1608|1638, 1679|1697, Fornost's 3926|108515, Rivendell, the catacombs...), 0 after; 12 sides with a
  way nobody mapped are left open on purpose. Doors leading elsewhere keep their doorway. tests/town_sides_smoke.gd.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
