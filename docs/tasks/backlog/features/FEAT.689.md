---
id: "FEAT.689"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House Kit"
verification: {"visual": "Ground meets plot edges and outdoor ways continuously with deliberate banks, ditch and road transitions. Preserve indoor floors and the world beyond the instance."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Sample both sides of adjacent street and yard edges under the instance transform, including a slope and a real drop."
deep_check: "Inspect the Bree gate approach, dike and yard at near and far range and after re-entry. Compare a world control."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit"]
stage: "in-progress"
branch: "feat/kit-fornost-wear-1221"
worktree: "mume3d-fornost-tharbad"
stage_note: "Prototype grade for 76 Bree hillside rooms plus connected smial geometry. Apply after freeze. Validate ordinary and vertical ways, doors, basements, outside view, cutaways and no change to the gates or Pony."
assignment: {"session": "01a290a3-bbc2-75e1-8f13-df40e1108778", "name": "House Kit", "machine": "archalpha", "worktree": "mume3d-fornost-tharbad", "branch": "feat/kit-fornost-wear-1221", "started": "2026-12-21T01:41:39Z"}
---

# FEAT.689 — Join outdoor instance ground across streets, plots and yards
## Goal and scope

House Kit chat, 2026-12-20. “Make a proper plan, create the tickets and start working on the root causes in Bree.”
Join outdoor instance ground across streets, plots and yards. See [goal 9 and its verification order](../../../plan/house-kit-track.md#prototype-roadmap).
Depends on FIX.1292. Cases include MAPEDIT.1483, 1490–1493.
Capture rooms: 117661, 117075, 117068

Fact and owner: space.meets_ground in bake/planes/footprint_levels.py.

## Acceptance

- Ground meets plot edges and outdoor ways continuously with deliberate banks, ditch and road transitions. Preserve indoor floors and the world beyond the instance.
- Preserve other cities and the Fornost entrance. No rollout or release from this work.

## Validation

Fast check — Sample both sides of adjacent street and yard edges under the instance transform, including a slope and a real drop.

Deep check — Inspect the Bree gate approach, dike and yard at near and far range and after re-entry. Compare a world control.

## Decisions and evidence

[ADR 0439](../../../adr/0439-house-kit-prototype-uses-one-building-plan-and-measured-supports-acros.md) applies.
The prototype at 204b121891 separates roofs and restores ground openings. It still shows coarse rear surfaces and uncovered special plots.
Each linked player report needs separate evidence. A passing fixture alone leaves visual acceptance pending.

2026-12-20 local prototype. ce6aed66c0 gives open FIELD plots beside planned homes worn soil from the installed ground pack. The scene probe found the sample on 117661 and 117614 and none on paved 117092. Room material checks passed (394). Ground shape, banks and approaches remain open.

2026-12-20 engine work, local prototype. d7e8fd98aa exposed the dry bed beneath the bridge. The room and active frame now share the bed classification. Test water, lava, existing terrain, bends and broken approaches separately. Review the rendered banks and southeast terrain before acceptance.

2026-12-20 local prototype. e741d61b7f joins the sampled dry banks, preserving approaches and adjacent heights. The first pictures exposed black ground on slopes because the default colour was opaque. The wide frame fixture failed, then passed all 388 checks after b9a7e63ea1 restored soil sampling.

2026-12-20 local prototype, pending review. 534bb18efc, 6b22a2bf05, bd22b8f1fc. Room and terrain textures now share the installed ground array in planned frames. Surface rank is applied once to sampled ground. Short steps and one-ended slope joins now have faces. Shallow dry slopes use common corners outside occupied plots. 431 terrain fixture checks and 438 scene checks passed. The instance floor sweep at 6b22a2bf05 saw no buried floors among 5,244 rooms in 217 frames. Compare the road and southern approach under <storage>/bree-soil1 and <storage>/bree-slope1. Steep terraces and broad streets remain visible.

2026-12-20, local prototype a7ed1c322c. A planned storey now grades the dry instance site under the actual footprint and eases onto surrounding soil. Reserved rock, water and neighbouring plots have independent checks. The room surface and its approach use the same height as the door. Frame land fixture passed 437 checks.

2026-12-20, regenerated prototype only. Instance floor smoke found 0 rooms incorrectly covered in 5242 rooms across 217 frames. This does not certify street joins, cutaways or far land. Follow the shared ground boundaries in FEAT.257, FEAT.259 and FEAT.260 on the graphics track.

## Handoff / resume

Keep open for visual verification, independent review and the user’s prototype check. See the [walkthrough](../../../plan/house-kit-track.md#bree-overnight-work-2026-12-20).

## Greater elevation inside Bree, 2026-12-21

User: “I mean, for that the bree hill in the city needs greater elevation”. Local 63ef119262 plans a 76-room grade under the streets and houses, gate datum unchanged. Hill Road from +2.4 via +4.4, +6.5 and +8.8 to +11.1. Preserve 0.3 m home thresholds. 05141edf31 shapes the shared ridge separately. Spec unapplied during d7e0ce9f63ba. Recheck vertical neighbours and foundations, both gate approaches, Hummock and Westhill, and capture the 117672 orbit 36, 0.68, 45 before accepting.

## Study and coverage checkpoint, 2026-12-21

Correction to the earlier grade. 117672 describes a rise east to the flat playground. Prototype 4260ca1984 plans +11.1 m to +11.5 m, homes +11.4 m and +11.8 m. Both offsets stay 0.3 m. Verify the cooked climb, flat play area, ridge seam, both return trips and the Pony roof sightline. The 76-room grade spec awaits application after clearance.

## Note 2026-12-21

Bree-hill isolated on fix/bree-hill-1221 @ da6d61699c. Dry run preserved local offsets for 76 graded rooms. Peak 8.7 to 11.8 m. Both home steps 0.3 m. 368 directed connections checked within the profile, max rise 2.3 m. 17 Python and 935 structure checks green. Pending actual bake, walk, screenshots and review. Separate from win1221r.

## Striped fields beyond 117711, 2026-12-23

Seen by the Graphics session in play-117711-h13.png: the fields beyond the houses show a regular striped tile pattern. Most likely frame_surface() in palette_opaque.gdshaderinc, which repeats the worn-ground picture every 4.2 units over whole fields (from 534bb18efc). Inferred from the measured period, not proved by switching it off. Details: storage/topics/bree-finish/1223/ground-look.md, item 4.
