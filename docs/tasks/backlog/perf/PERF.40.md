---
id: "PERF.40"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.40 — far shadows cut and the LOD threshold per preset (HLOD study, package 1)
Depends on: PERF.1 (the tour). Study: docs/perf/hlod-lod-study.md.
## Goal and scope

The study of 2026-11-27 found shadows are two thirds of all drawn primitives in every view (Fangorn map view 4.87 of
7.27 M; Bree 0.66 of 0.97 M), and the sun's shadow off cuts primitives 3x. First: run `tools/hlod_study_probe.gd` on
arch (it was full during the study) for the same three views at 117089 and 20326. Then, with PERF.5: casters past a
reach (start at 60 units, by preset) stop casting (shadow-only twins and caster flags by range, as NatureKit's tree
shadow twin does), the forest band's chunks cast only near (they cost 0.31 M shadow prims and draw nothing in view),
and `rendering/mesh_lod/lod_change/threshold_pixels` 2.0 on the laptop preset (1.0 elsewhere), each preset's value
stated in this ticket.

## Acceptance

- The probe's rows on arch and the ThinkPad before and after; shadow prims at least 40 % lower in the map view.
- Pictures at play distance unchanged (shadows near the figure as before).

## Validation

The tour (PERF.1) before and after on both machines; quick gate. No bake.

## Handoff / resume

Updated: 2026-11-27
Implemented: nothing (study)
Next action: arch rows of the study probe
