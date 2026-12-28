---
id: "FEAT.851"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f"
verification: {"visual": "Both harbours show distinct trades with routes open"}
topic_plan: "self"
fast_check: "Check placement ids, models and clearances at both harbours"
deep_check: "Inspect visible furnishings against room texts and new street plate after shared bake"
implementers: ["01a2ba48-15a0-7892-b09f-ea0ded9eaa7f"]
stage: "in-progress"
branch: "feat/havens-props-1228"
worktree: "mume3d-havens-props-1228"
assignment: {"session": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "name": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "machine": "archalpha", "worktree": "mume3d-havens-props-1228", "branch": "feat/havens-props-1228", "started": "2026-12-28T09:57:20Z"}
---

# FEAT.851 — Furnish special buildings and trades in Harlond and Forlond
## Goal and scope

User on 28 December 2026 requested “Please go on and implement the special buildings and unique props from the study. Add detail to both Harlond and Forlond. Make decisions yourself and push this topic.”

Follow studies/grey-havens-2026-12-28 in indemma-knowledge. Preserve MAPEDIT.1579 street layout and FEAT.843 galleries. Use the existing prop catalogue and room readings. The bridge catalogue lists benches but the actual plank span has none. Keep its western sightline and centre free.

## Acceptance

- Distinguish the two markets and two tailors, supply and fishing trades, lab, pipe lounge, private study, tower and bridge through furnishings specific to their rooms.
- Preserve doors, walks and stairs, existing unique details and open quay space. No permanent cargo that depends on a visiting ship.

## Validation

Capture rooms: 1654, 1663, 1687, 1737, 1739, 1730, 1762, 1764, 1776, 101443, 17870

Inspect the rooms after the shared bake. Verify asset references, bounds and imports before handover.

## Handoff / resume

Codex owns the branch feat/havens-props-1228. Verify with two static reviews before Godot.
