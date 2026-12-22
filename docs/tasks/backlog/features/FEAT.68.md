---
id: "FEAT.68"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
legacy_id: "FEAT.63 (height/step4 before renumbering to FEAT.68)"
owner: "unassigned"
closed: "2026-10-29"
---

# FEAT.68 — Performance: keep the dressing (borders, filler forests), make it cheap: batching, LOD, building off the main thread
Renumbered 2026-10-18: FEAT.63 on height/step4 until main gave FEAT.63 to another task (the 2026-10-14 dressing requests); code comments say FEAT.68 now.

## Goal and scope

Keep every piece of dressing the user likes and make it cheap, instead of cutting it. The user, 2026-10-18: "With the
border pieces you mean like forests added outside of the map? I loved them, they really add to immersion. We should
have them, and look for ways to tune graphics, loading and procedural generation instead."

Two kinds of dressing: the forest band outside the map's rooms (ForestBand, MapFiller: TODO 2.13) and FEAT.67's room
borders (about 13.4k pieces in the borders smoke's views, up from 5.7k). Both stay. Ways to make them cheap:
- batching: MultiMesh per kind and per area (one draw for many trees or rocks), shared materials;
- LOD and impostors: fewer triangles and billboards with distance, culled past the view;
- building off the main thread: generate the pieces' transforms in worker threads, hand only the finished batches to
  the scene; spread the building over frames (no long frame on arrival);
- caching: keep the generated placements per area, seeded, so a revisit doesn't regenerate;
- measured, not guessed: tools/frame_cost_probe.gd and the long-frame log, before and after, on the desktop and the
  Intel laptop (ThinkPad).

## Acceptance

- The same dressing drawn (count and look); frame time and the longest frame on arrival at least as good as before
  FEAT.67 on the desktop, and within the laptop's budget.

## Validation

frame_cost_probe at 3-4 places (a forest edge, 8209, a town, Mirkwood) before/after; long frames on arrival; the
user's look.

## Decisions and evidence

The border pieces count from the FEAT.67 borders smoke (docs/tasks/backlog/features/FEAT.67.md).

## Handoff / resume

Updated: 2026-10-18 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: measure frame cost and arrival long frames at the places above on height/step4
Blockers / unverified: none
Proposed TODO / changelog text: none yet
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §2): superseded; PERF.14/25 context; commit b01eda0fd carries FEAT.63's id by a slip; merged into FEAT.136
