---
id: "PERF.41"
kind: "perf"
status: "needs-verification"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "84bb82a0738e 2026-12-05"
asked_user: "2026-12-08 84bb82a0738e e6d90e85a2896e8d the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
branch: "perf/41-visibility"
stage_note: "acceptance question (range rule tested; a lit daylight capture at zoom 21/35/52 is not taken): on Balanced at Fangorn and Bree, are primitives down 20% or more and does nothing vanish when zooming out?"
---

# PERF.41 — one rule for visibility ranges: by size, by preset, following the zoom (HLOD study, package 2)

## User acceptance draft 2026-12-07

- At one fixed daylight spot in Fangorn, use the Balanced preset and compare third-person zoom sizes 21, 35 and 52. Nearby geometry must not vanish as the camera draws back; nearby tree shadows must stay.
- Repeat at Bree for props.
- In Fangorn's first-person eye view, check that the forest band is drawn near and cut off far away.

The shots session prepares and judges the comparison views. The user can then judge the look. The acceptance's primitives and draw-call measurements at Fangorn and Bree remain outstanding; this draft supplies no images, measurements or verdict.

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

## Done 2026-12-05 (branch perf/41-visibility; PERF.4 folded in here)

- One owner: `src/runtime/render/draw_reach.gd` (DrawReach) sets every visibility range and shadow cast in src/:
  decor() and small() by size (a piece ends where it stands under PIXELS[preset] pixels: near 24, normal 12, far 8;
  past 128 units no end), within() for a builder's own reach, camera_end() for effects and words (not decorative),
  none()/cast()/shadow_only()/put_back() for shadows, tree() for Tree shadows. Ranges are reaches from the BODY plus the
  camera's distance, set again by follow() (MapLighting.frame()) when the zoom moves 4 units: nothing around the
  character thins out as the camera draws back; in first person the reach is the reach. Fade DISABLED with a margin,
  SELF only for a prop's small pieces.
- Deleted copies: PropDetail.THIN_END/THIN_MARGIN/DISTANCES/thin_end(), NatureKit.cast_tree_shadow()/TREE_SHADOW_NEAR/
  trial_range() and tree_trial.json `ranges`, SideDraw.SMALL_RANGE/range_of(), the fixed ranges of CoverClutter (now
  within(), following the zoom) and TerrainDressing's kit trees.
- The census as a rule: docs/contracts/facts.json row `draw.reach` forbids any `visibility_range_*` or `cast_shadow`
  write in src/ outside DrawReach (tests/test_fact_owners.py), known copies 0. Guards: graphics_settings_smoke
  (check_follow, check_tree_shadows), block_batch_smoke (check_detail).
- Numbers (Mirkwood leg, main -> branch, draws / primitives): Full 745 / 3.05M -> 747 / 3.05M; Balanced 701 / 2.58M ->
  707 / 2.62M (near tree shadows now kept when zoomed out); Laptop 500 / 0.435M -> 502 / 0.427M. The map-view
  acceptance at Fangorn and Bree (sizes 21, 35, 52) is not measured; see PERF.40's findings: on this leg the cost is
  near casters in four cascades, not far pieces.

## Handoff / resume

Updated: 2026-12-05
Implemented: DrawReach (one owner, by size and preset, following the zoom) on perf/41-visibility
Next action: land; pictures at sizes 21, 35, 52 (nothing vanishes when zooming out; Balanced's near tree shadows stay)

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture: the words ask that ranges follow the zoom (nothing vanishes when zooming out) and that the forest band has ranges again in first person; no room was named and no picture was taken
Missing view: Fangorn (and Bree for props), daylight, one fixed spot: third-person at zoom sizes 21, 35 and 52 on the Balanced preset (nothing near vanishes, near tree shadows stay), plus Fangorn's first-person eye view showing the forest band drawn near and cut far
