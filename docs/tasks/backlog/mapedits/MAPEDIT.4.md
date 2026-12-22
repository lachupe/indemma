---
id: "MAPEDIT.4"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.4"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "387-396"
closed: "2026-10-15"
---

# MAPEDIT.4 A Grey Havens block stands apart from the city across water

## Current triage

Grey Havens and other town blocks were implemented; keep visual acceptance rather than claiming unseen map presentation complete.

Evidence: ["TODO.md:387 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 387–396

- **MAPEDIT.4 A Grey Havens block stands apart from the city across water** *the user, 2026-10-04, screenshot by
  Starlight Garden (#1636, 44,-79, in patch:mume:10231973)*: "This has to be part of the city, not some separate block."
  North of the garden and its plank deck, a walled block with two roofed houses stands alone across a strip of sea
  that runs between it and the town's paving. Ticket: FIX.78.
  The user, next: "Also 1633 and its easter rooms cannot be separate instances. They got to be part of the city", and
  "Dammit and 1709, it got to be all ALL ROOMS IN THE CITY part of the city, just up there, nbot in some field as a
  single room!" So FIX.78 covers every room of the Grey Havens drawn as a separate instance or a lone room outside the
  city, and the same pattern in the other towns is counted. Done on branch fix78-havens-block (FIX.78), unseen; the
  other towns (Bree, Ost-in-Edhil, Fornost) on fix78-towns, unseen.

## Handoff

### 2026-10-15 eye-mapedits (batch eye-mapedits: MAPEDIT.4, 7, 12, 13, 16, 20, 21, 24, 25, 26, 28, 29; branch worktree-agent-afc6248a43e31adb1)

Off-screen pictures (xvfb, Forward+ on the RTX 3060 Ti, the user's overlay as committed, noon) in /home/aza/mume/captures-2026-10-15/eye/; the user's checklist is docs/visual-checks.md, section J, entry J-MAPEDIT.4.
Pictures: MAPEDIT.4-1636-play, -1636-wide, -1636-eyes, -1633-play, -1709-play, -117687-play, -13384-play, -102571-play.
Reading: looks right. The block north of Starlight Garden (1636) stands on the city's paving with no sea between; the Courier Service (1633) is a walled two-room house among the streets; the Observation Post (1709) a walled terrace on the eastern wall; Seer's Lodging (117687) in Bree's streets. Seen besides: three thin straight black lines across the sky in -1636-wide (not identified); the Drowning Pool (13384) too dark at play framing to judge.
State: open -> needs-verification (built by FIX.78; only the user's look remains). No edit; undo: none.

### 2026-10-15 the user's look (session mume-cf)

Accepted in the game: "1636, 1633, 1709 all look good, done". A missing wall east of Rocky Crag (1619), seen on the same walk, is its own ticket. Status: done.
