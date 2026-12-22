---
id: "P.17"
kind: "feature"
status: "done"
priority: "P2"
area: "performance"
legacy_id: "P.17"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5166-5177"
closed: "2026-11-02"
---

# P.17 A Graphics settings dialog

## Current triage

Graphics dialog built; persistence/window/fullscreen/tree controls need actual-user acceptance.

Evidence: ["TODO.md:5166 (live snapshot 2026-10-12)"]

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5166–5177

- **P.17 A Graphics settings dialog** (F H · U M · I H · C M) *the user, 2026-10-09: "We need some kind of graphics
  settings dialog, it seems"; on what it holds: "Existing + perf knobs, plus renderer selection. I guess the usual
  resolution, fullscreen, windowed? We also have the trees work stuck somewhere, where we have different quality of
  models already for one case."* Game > Graphics... replaces the Renderer and Frame rate cap submenus. It holds:
  renderer (applies on restart, as now), window mode (windowed, fullscreen, borderless) and resolution, frame rate
  cap, render scale (P.16), shader warm-up (auto, on, off), shadows (on, off), small-prop detail distance (P.1 L2's
  70 m), tree detail (the tree trial's full and light "2k" sets, FIX/A tree trial in section A: the user's walk there
  was ~7 fps with the full set), and a preset row (Laptop, Balanced, Full). Waits for P.16's render scale branch;
  built as one package after it.
  - **Built 2026-10-09 (graphics-dialog dea6c6c0).** Left: the user's look at the dialog in a window; whether the
    stored window mode and size come back at the next start; View > Full screen still toggles for the session only
    (not stored); the tree row only matters once the tree trial ships on.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
