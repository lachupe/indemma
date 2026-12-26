---
id: "FEAT.794"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Graphics"
verification: {"visual": "The Shire foreground has a fine fruit tree crown with readable branches through zoom"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "far_levels_smoke"
deep_check: "tree_kit_switch_smoke"
track: "Improving visuals track"
implementers: ["01a2af97-804c-7922-99be-aa7a1a71ddcc", "Graphics"]
stage: "in-progress"
branch: "trial/trees-794"
worktree: "mume3d-trees794"
stage_note: "Trial only. User: Yes, let's try it with the apple tree and the broad oak. Show me the before and after, and check what it costs us performance wise, particularly on the laptop. Keep working!"
assignment: {"session": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "name": "Graphics", "machine": "archalpha", "worktree": "mume3d-trees794", "branch": "trial/trees-794", "started": "2026-12-26T02:16:08Z"}
---

# FEAT.794 — Shire orchard crowns at Full quality and through zoom, starting with the left apple tree
## Goal and scope

The user in Graphics, 2026-12-26. “I particularly do not quite like that free in shire screenshot. On the left side. This was supposed to be the high end shot. And this kind of trees end up everywhere now.”

Judge the foreground orchard group on Full. Start with the mature split trunk and check the same crown problem on other broadleaf trees before any family-wide replacement. Follow the model process, reuse existing sources first. Preserve reading-driven tree choice, seasonal identity, footprint and height.

## Acceptance

- In the existing Shire framing, near leaves read as clusters with gaps and a distinct branch structure. The crown must still read as a fruit tree. Check at player height, on approach and through continuous zoom.
- Check silhouettes, colours and transition distances on Full and Laptop. Compare frame and GPU time, material count and triangles with the baseline on the same hardware. Preserve the laptop budget and verify in a dense stand as well as the orchard.
- No global distance change to disguise a near model. Coordinate any change to mesh.levels or level.bias with Performance.

## Validation

Compare keep/showcase/alpha/img/m1.jpg and candidate c-m1a-shire.jpg, room 1882, orbit 90 0.25 22 at hour 15. Use far_levels_smoke and tree_kit_switch_smoke for model levels. No new captures until requested.

## Decisions and evidence

The Full shot uses orchard cover. Visual match suggests Orchard_Apple_Tree_B, A and C. Confirm the individual placement before changing a model. These pieces lack authored levels. Named fruit trees also use A and B. See storage/graphics-abc-1225/shire.md. The previous broadleaf study FEAT.321 was closed on 2026-12-25. This is a new finding against the showcase.

## Note 2026-12-26

Capture rooms: 1882
