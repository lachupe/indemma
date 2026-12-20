---
id: "FEAT.689"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Ground meets plot edges and outdoor ways continuously with deliberate banks, ditch and road transitions. Preserve indoor floors and the world beyond the instance."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Sample both sides of adjacent street and yard edges under the instance transform, including a slope and a real drop."
deep_check: "Inspect the Bree gate approach, dike and yard at near and far range and after re-entry. Compare a world control."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778"]
stage: "fixing"
branch: "feat/bree-3d-miniature-city-icon-1219"
stage_note: "Measure outdoor ground material and upper wall supports on the Bree prototype."
assignment: {"session": "01a290a3-bbc2-75e1-8f13-df40e1108778", "machine": "archalpha", "started": "2026-12-20T00:38:56Z"}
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

## Handoff / resume

Keep open for visual verification, independent review and the user’s prototype check. See the [walkthrough](../../../plan/house-kit-track.md#bree-overnight-work-2026-12-20).
