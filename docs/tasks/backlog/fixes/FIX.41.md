---
id: "FIX.41"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.41"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2664-2677"
closed: "2026-11-02"
---

# FIX.41 Fornost needs the same roof work as Bree

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2664 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2664–2677

- **FIX.41 Fornost needs the same roof work as Bree** (F H · U H · I M · C M) *the user, live test 2026-10-03*:
  Fornost's houses and indoor rooms should be roofed and closed as Bree's are now (lids on the rooms and on grouped
  houses, walls, ceilings inside; 4.4, 5.6, 1.19's "roofs and lids on rectangles", which a group's houses still lack).
  Align it with the map data's improvement for roofs instead of hand rules: the proofreading's accepted class A
  (archive: proofreading/review.md (git tag docs-archive-2026-10-21): A1, CITY rooms with no sun flag (shops, offices, bedrooms) become roofed rooms, 597;
  A3, pens and roofless towers stay open air; A9, terraces and wall walks one storey up in the open; A11, a part roof
  drawn as a look) once it is fed in (archive: tasks/heavy-work/TASK.md (git tag docs-archive-2026-10-21) tasks 0-2). Read with FIX.38 (Fornost's empty
  side), FIX.39 (the warriors' guild floor) and 2.1b (Fornost's layout); Fornost's rooms are mostly Instance type.
  **The roofs done 2026-10-03** (CHANGELOG, FIX.50's town roofs): 48 of Fornost's 111 CITY rooms with no sun flag
  roofed as hand entries (A1, the Rangers' guild by its words; 48 with 3855 and 3874, roofed as A1 but open
  questions under FIX.50); 63 streets, gates and tower tops left open. Whether the grouped houses' lids and walls read
  as Bree's is unverified (needs a picture); 2.1b (the layout) is not part of it.
  **Seen 2026-10-08 (branch walls, off screen at 3896 and 3883):** Fornost's houses are roofed and walled; nine of
  their lids hung over rooms drawn at half a cell (MAPEDIT.14, fixed). 102 of its 124 roofed rooms wear a lid.

## Handoff

### 2026-10-15 build-mapedits

The user's answer on roofed groups (LEGACY-roofs-and-town-edges-from-the-walls-pass-of-2026-10-08, option b) is
built on branch `worktree-agent-a0cd8211bbff406ad`: every roofed group has its lid whatever its size, off while the
character is inside. Fornost's keep group (4000 Behind the Gate, The Great Hall, 15 rooms) is roofed from outside now:
/home/aza/mume/captures-2026-10-15/build/ROOFS-3998-fornost-outside-{before,after}.png. Status unchanged here; the
roofs record is needs-verification.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
