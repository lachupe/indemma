---
id: "PERF.43"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.43 — space and town-block stand-ins in the window's far ring (HLOD, baked)
Depends on: PERF.37-39 landed and measured. Study: docs/perf/hlod-lod-study.md. Part of PERF.23 (the merge step).
## Goal and scope

The window builds every room within 8 cells (128 units) in full detail (~1.1 MB each, 91 % CPU-side nodes), and
level 0 draws the rest. A middle level: for each miniature, city, village (one space each) and for town blocks, the
bake makes one merged low-poly stand-in (its buildings, walls, roofs; no props) as a release step. At run time the
stand-in is the `visibility_parent` of the space's detail (DEPENDENCIES fade, margin ~16 units); then the window builds
detail only to ~60 units and shows stand-ins beyond, so rooms 60-128 units out are not built at all: the memory win
(an estimated 100-200 MB a window in towns) as well as draw calls.
Rules: exits, arrows, entrances, portals, figures and labels are never in a stand-in nor under its visibility parent;
a stand-in exists only for a space whose rooms are all discovered (Discovery mode), a discovery rebuilds it; an edit
since the last bake draws its rooms live.

## Acceptance

- Bree and Fornost: draws and primitives in the play and map views, nodes and RSS, before and after; pictures equal
  at play distance, no pop visible at the switch.

## Validation

The tour and the study probe on both machines. A batched baked landing only (never alone).

## Decisions and evidence

Design (chunking, which spaces, the window's new reach) for a Fable adviser before any code.

## Handoff / resume

Updated: 2026-11-27
Implemented: nothing (study)
Next action: Fable design review
