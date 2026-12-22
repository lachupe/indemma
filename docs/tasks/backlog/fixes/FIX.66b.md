---
id: "FIX.66b"
kind: "fix"
status: "superseded"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.66b"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2023-2027"
closed: "2026-10-29"
---

# FIX.66b Both ways: the drawing side

## Current triage

Implemented on `codex/fix-66b-unclaimed-strips`: outdoor CITY sides facing unused
space in a partially occupied cell draw as frame ground. Map report schema 3 lists
the intervals and counts them per area. Visual acceptance remains unperformed.

## Implementation and handoff (2026-10-13)

- Worktree: `/home/db/mume/indemma-fix66b`, based on main `efa248de`.
- `SideGaps` finds precise empty intervals in the drawn frame/storey, excluding
  wholly empty perimeter cells, footprint claims, deathtraps and other lift bands.
  `MapRoomView.side_pieces()` marks only plain boundary pieces; whole and segmented
  sides use the same correction. No authored geometry, found layer or source grid changes.
- Indoor walls, authored side kinds/boundaries, regional town edges and doorways stay closed. This is
  FIX.66b's explicit frame-ground treatment for partial-cell gaps; FIX.57's full
  perimeter/footprint closure remains in force. An authored wall can still appear
  in the diagnostic because it preserves a statement over an incomplete layout.
- `map_report` / `geo verify` return `unclaimed_strips`, with room/stable key,
  frame/storey, side and interval; JSON, text, totals, area counts and filters agree.
- Focused regression: `tests/unclaimed_strips_smoke.gd` covers every compass side,
  actual missing wall meshes, the whole-side path, exclusions, closure protections,
  reporting and disappearance after the adjacent room fills its cell.
  Rendering reads only drawn neighbours, so unentered rooms do not expose a gap
  through a changed boundary while Discovery mode is on.
- Report changes are small additive edits in this isolated branch. Advisory claims
  on the report files also exist for `worktree-agent-a90080d6e7fb1dbe9`; shared files
  and that branch were not edited. Integrator should reconcile any concurrent changes.
- Validation logs: `/home/db/mume/storage/fix66b/`. Final evidence is recorded below
  after the focused regression and worker gate. No capture or live screen was requested.
- Landing: designated integrator only. Revert this branch's code to undo the
  presentation/report change. Proposed task state is `needs-verification` until
  the user inspects a partial-cell town edge; no found refresh or rebake is needed.

## Validation evidence

- Final worker gate: **PASSED**, six of six Godot checks (none cached) and six
  Python modules, 236 seconds including 17 seconds waiting for slots. Command:
  `tools/quick_gate.sh --base=efa248de unclaimed_strips_smoke segments_smoke map_report_smoke`.
  Summary: `/home/db/mume/storage/fix66b/quick-gate-final.log`; complete logs:
  `/home/db/mume/storage/fix66b/final-gate/`.
- The reproduction run with the correction disabled exits 1 on nine assertions:
  unwanted wall kinds/meshes on all four sides and the whole-side case. The
  corrected fixture passes; the final regression has 68 checks including
  discovery, authored side kinds and regional town edges.
- `segments_smoke` passes 1,079 checks on the shipped map. Its two synthetic
  windows now configure their building index before ownership checks; the first
  gate exposed that existing nil-catalogue fixture defect.
- The shipped report reads 29,991 rooms and finds 11 intervals (Fornost 5,
  no area 6). A headless scene probe builds all affected rooms: Guild Street
  (3896), south interval 218.5..219.0 in `patch:mume:1685212`, draws frame ground;
  the other ten intervals retain indoor walls. See `shipped-report.json` and
  `drawn-gap-probe.log` under `/home/db/mume/storage/fix66b/`.
- Visual appearance in the map and play cameras remains unchecked. No capture,
  Intel-GPU run, live overlay edit or found/bake regeneration was performed.

Evidence: ["TODO.md:2023", "src/runtime/rooms/room_sides.gd"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2023–2027

  - **FIX.66b Both ways: the drawing side** (F M · U M · I M · C S): a room's side facing a part of a cell that no room
    or footprint claims gets a wall piece of its own (src/runtime/rooms/room_sides.gd), which stands alone where the neighbour
    beside it is shorter; such strips should not arise from hand squeezes now, but a code fix would draw a town room's
    side facing an unclaimed strip as the frame's ground (or close the strip with the neighbour's wall) and count them
    in map_report, so a layout that leaves one is caught without a picture.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §2): superseded; one gap at exits, both paths; merged into FEAT.141
