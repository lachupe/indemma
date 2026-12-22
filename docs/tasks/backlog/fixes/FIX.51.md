---
id: "FIX.51"
kind: "fix"
status: "done"
priority: "P3"
area: "bugfix"
legacy_id: "FIX.51"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2288-2301"
closed: "2026-10-12"
---

# FIX.51 Rampart Road (1608, Grey Havens) is lit dim as if indoors

## Current triage

Explicitly closed 2026-10-08 by Y.3; daylight seen off-screen. Older carved-pattern diagnosis superseded.

Evidence: ["TODO.md:2288", "git a75ea6c5", "off-screen FIX78-1608-before picture cited inTODO"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2288–2301

- **FIX.51 Rampart Road (1608, Grey Havens) is lit dim as if indoors** (F H · U H · I M · C S) *the user, 2026-10-03*.
  Most likely cause, from reading (not yet confirmed by a run): its words say "A ladder with stone steps has been carved
  out of the city wall", and `under_rock_words` (`tools/found_gd/layout/rule_settings.gd:216`) matches "carved out of" anywhere in
  the text, so `SkyRule.under_rock()` puts the open street under rock. The phrase describes a feature in the room, not
  the room itself. Fix the rule rather than the room: do not take "carved out of/from/into" (and likely "hewn") as rock
  when what is carved is a stair, ladder, steps, niche or seat, or when the room is a street with a sun-reaching
  terrain; a CITY room whose name is a road or street stays open. Confirm headless with SkyRule on 1608 first, then
  count which rooms leave rock with the change and check that real carved halls (Moria, the Blue Mountains) keep it.
  **Open: covered by Y.3 (Map Analysis).** Confirmed headless on 2026-10-03 (P3): SkyRule put 1608 under rock through
  "carved out of" in `under_rock_words`. P3 tried a narrower carved pattern and dropped it in favour of Y.3. The
  pattern ignored "carved" when a stair, ladder, niche, seat, statue or the like came before it in its sentence. It
  changed 19 CITY/INDOORS rooms, none in Moria or the Blue Mountains: 11 to the open sky, 8 from rock to a roof.
  **Closed 2026-10-08:** fixed by Y.3 (a75ea6c5, "the rock words stop firing on surface towns"): RoomSky gives 1608
  the open sky, and it is drawn in daylight (/home/aza/mume/captures-2026-10-08/havens/FIX78-1608-before.png, off screen).
