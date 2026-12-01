---
id: "PERF.41"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.41 — one rule for visibility ranges: by size, by preset, following the zoom (HLOD study, package 2)
Depends on: PERF.40. Study: docs/perf/hlod-lod-study.md. Refines PERF.4.
## Goal and scope

Ranges today are set in 14 files by hand; props have them at Bree (1,646 of 2,601) but hardly in Fangorn (197 of 994),
no tree batch or band chunk has one, and FIX.552 removed the band's because a range is the CAMERA's distance and the
third-person camera moves out with the zoom. One function sets every decorative node's range end from its size (a
piece stops where it would stand under ~N pixels) and the Graphics preset, measured from the body: end = reach +
the camera's distance to the body, set again when the zoom settles. Fade DISABLED with a margin (no transparent-path
cost); SELF only for small near pieces (PropDetail). A census test forbids decorative geometry over N triangles with no
range (a ratchet to 0). Never ranged: exits, arrows, entrances, figures, labels, landmarks (the dial owns those).

First person first: there the camera is the body, so the forest band's chunks can have a range again (FIX.552's
reason does not apply); in Fangorn's eye view the band is 3.8 of 5.6 M primitives in view.

## Acceptance

- Map view at Fangorn and Bree: primitives -20 % or better, draw calls lower; nothing vanishes when zooming out
  (pictures at sizes 21, 35, 52).
- The census ratchet at 0.

## Validation

The study probe and the tour before and after on both machines; quick gate. No bake.

## Handoff / resume

Updated: 2026-11-27
Implemented: nothing (study)
Next action: the API's design (one helper, which classes, the zoom hook)
