---
id: "FIX.59"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.59"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2122-2140"
closed: "2026-11-02"
---

# FIX.59 Armazac's house and the Crystal Chamber, Grey Havens (Forlond)

## Current triage

Armazac/Crystal Chamber hand changes; residual miniature/prop appearance still pending.

Evidence: ["TODO.md:2122 (live snapshot 2026-10-12)"]

## Night havens pass (2026-10-15, mume-da/night-havens)

Re-measured headless on origin/main 6a41807b8; nothing of this record is left to build here:

- The places hold and are held by tests/havens_block_smoke.gd (PLACED): the Laboratory (1762) at 21,-76, Armazac's
  Home Sweet Home (1777) in the north half of 21,-77 and the Pipeweed Lounge in the south half, A Book Lined Study
  (1765) in its own cell 21,-80 (stack:map:1765) with The Crystal Chamber (17836) a storey straight over it.
- What is left of the record lives in two other records: **the crate standing on the character at Armazac's Entrance
  (1761) is FIX.110** (prop placement, another package's tonight), and **the study and chamber drawn with walls but
  no lid is diagnosed under FIX.50** (MapBuildings.key_of() sees no way out under the open sky: their only way leads to
  the roofed bridge 1764; the recommended fix opens the bridge by its words and needs a spaces.json rejection of the
  split house `house:1764>1765#2` plus a found.json refresh).
- What waits: the user's walk through Armazac's house (the 2026-10-04 line: "the user will walk it and say how the
  building should be laid out"). Rooms to look at: Armazac's Entrance (1761), the Laboratory (1762), Armazac's Home
  Sweet Home (1777), the Pipeweed Lounge (1776), A Book Lined Study (1765) and The Crystal Chamber (17836) up its stair.

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2122–2140

- **FIX.59 Armazac's house and the Crystal Chamber, Grey Havens (Forlond)** (F H · U H · I M · C S) *the user,
  2026-10-03*:
Done 2026-10-03 (P1, 'The Grey Havens placed by hand'): the Laboratory at 21,-76, Armazac's Home and the Pipeweed Lounge in 21,-77, the Crystal Chamber over the study (stack:map:1765); history in docs/history/todo-done-2026-10.md
  - **The Crystal Chamber (17836) straight over or under A Book Lined Study (1765, 21,-80)**, not beside it at 20,-80.
    The user said "right below its parent"; the map has it as 1765's way **up** (17836 down to 1765), so place it
    by the way, over the study, unless the room's words say it lies below; confirm in the batch. Part of FIX.52.
    **Decided by the user** (via the coordinator, 2026-10-03): on top of the study, one storey up, directly over it
    inside the study's own cell (21,-80), as its second floor; the study's words ("A large spiral stairway leads to
    the second floor") and the chamber's (a view over the ocean west and the towers east) agree. "Right below its
    parent" meant attached to the study, not beside it. A hand entry (the 1768 recipe: a house miniature of both).
    **Not right yet (2026-10-04, off-screen capture):** the study and the chamber are drawn in the bridge's cell
    (A Small Bridged Stream, 1764), not in the study's own cell south of it. Cause, from a headless probe: the rules
    make the foyer, the bridge and the study one house (`house:1764`, a miniature), and the hand stack `stack:1765`,
    anchored on the bridge, nests inside that house, so "footprint own" cannot apply (by=hand, parent house:1764).
    Open questions: the user will walk it and say how the building should be laid out (2026-10-04).
  **Done 2026-10-03 (P1, commit body "The Grey Havens placed by hand")**: the Laboratory at 21,-76, Armazac's Home the
  north half and the Pipeweed Lounge the south half of 21,-77 (hand positions and sizes); the Crystal Chamber over the
  study (stack:map:1765), as the user decided: chamber storey 1 of the study's house in place. Checked headless; the picture is unverified.
  Seen 2026-10-08 off screen (/home/aza/mume/captures-2026-10-08/havens/FIX59-1765-before.png): the study in its own cell 21,-80 with its door north and a spiral stair (the 2026-10-04 note of it standing in the bridge's cell no longer holds: stack:1765 stands at 21,-80); at Armazac's Entrance a crate prop stands on the character, FIX.94; tests/havens_block_smoke.gd holds the places.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin, mume-da/night-havens. No change tonight (the places were already held by
havens_block_smoke). Next action: the user's walk of Armazac's house; the crate is FIX.110, the study's lid FIX.50.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
