---
id: "MAPEDIT.5"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.5"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "397-402"
closed: "2026-10-29"
---

# MAPEDIT.5 The sea's sides: an explicit list, the shoreline rule dropped

## Current triage

Explicit user-listed sea sides supersede inferred shoreline rule; residual straight water seam belongs to FIX.112.

Evidence: ["TODO.md:397 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 397–402

- **MAPEDIT.5 The sea's sides: an explicit list, the shoreline rule dropped** *the user, 2026-10-04*: "That would be:
  104384, 104385, 104386, 104387, 104388, 104389, 104390, 104391, 104392. Rooms like 108298, 1368, 1367 should have a wall
  to the west, where it is due. Shoreline rule is a mistake and only exceptions should be treated differently. A few
  more exceptions: 110691, 110690, 110701, 110700, 110698, 110699, 110704, 110563" (with 104383 named before). So
  FIX.69(a)'s inferred sea_edge sides go; only the listed rooms are open sea (or a sea cliff with rocks along its top,
  like 255, where the words say cliff); every other room keeps its usual walls. Owner: Map soil (soil-crag amendment).

## Handoff

### 2026-10-15 sea-mapedits (batch sea-mapedits: MAPEDIT.2, 5, 6, 3; FIX.112, FIX.69, FIX.113)

State: needs-verification. Branch: worktree-agent-ac3229b7ae080eb6c (worktree .claude/worktrees/agent-ac3229b7ae080eb6c); pictures off screen
(xvfb, the shipped layers, noon), Forward+ `-after.png` and, for the shader, Compatibility `-after-compat.png`, in
/home/aza/mume/captures-2026-10-15/sea/. No found.json refresh is needed (nothing of the layout or the layers changed).
Verified headless, room by room: every side without a way of 104383-104392, 110691, 110690, 110701, 110700, 110698,
110699, 110704, 110563 is an open sea edge (MapPresentation.boundary() kind none, `sea`), and 108298, 1368 and 1367
keep their west side (a hedge): tests/waterfront_smoke.gd, new checks (data/overlays/sea_sides_hand.json unchanged).
The residual straight seam (FIX.112) is fixed: the rooms of the sea take the world's sea's colour and mottle, eased
into a river's water (the Lhun 104375/104393) or shallows between the cells' middles along a wandering line, not on a
side. Pictures: MAPEDIT5-104386-west-before.png against -after.png / -after-compat.png; MAPEDIT5-110690-orbit-before.png
against -after.png / -after-compat.png.
For the user's eye: The Gulf of Lhun (104386) looking west, Swirling Currents (110690) looking west; pass = "the whole
west edge should already be open sea": one water, no rim, no rocks; 108298/1368/1367 with their west hedge.
Left (FIX.69 item 1): looking east from the open sea (MAPEDIT5-104386-east-after.png) a thin straight dark line runs
along the gulf's west edge: the rooms of the sea stand at -0.60, the world's sea is drawn 0.3 lower (its land less
LAND_UNDER, -0.90), and the soil skirt closes that step. Undo: revert the batch commit.

### 2026-10-15 sea-mapedits, round 2 (branch sea2: the user's answers 17 and 18)

The user, 2026-10-15 (answer 18): "yes, add River Lhun 104393 and 104394 to the sea list" (their west sides open sea, no rocky bank). The hand list now has 104393 and 104394, west side only (see MAPEDIT.2's round-2 note);
tests/waterfront_smoke.gd checks their west sides are open sea.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; the sea mask replaced the list
