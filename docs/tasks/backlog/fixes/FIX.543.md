---
id: "FIX.543"
kind: "fix"
status: "open"
priority: "P2"
area: "tools/bake"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 746812def (2026-11-16) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.543 — preview_bake bakes room moves against the stale shipped found.json
## Goal and scope

`tools/preview_bake.sh` never runs the found refresh, and the land stage takes the world rooms' positions from the shipped
`data/overlays/found.json` `bake` section (`bake/spaces.py` client_spaces(): world.json `spaces_from: "found"`), not
from the census or `bake_input.json`, which do carry the branch's hand positions. So a preview of any hand MOVE in
`layout_hand.json` bakes the land for the rooms' OLD places, while the client draws them at the new ones. The rooms float
as flat plates over unraised ground, and water may pool in the gap. A landing package refreshes found.json before its
bake, so releases are not affected; preview-vs-package differences seen elsewhere may have this cause.

Found on MAPEDIT.850 (2026-11-16): three previews of the Scary valley move (2783, 2733, 2736 from x 196 to 189) all showed
2736 as a plate and the valley flooded. The preview's surface.json plates stood at 2783 (196,-68), 2736 (197,-69) and
2715's old cell, while census_storyoff.json and bake_input.json had 189. The caches reported the same inputs
("read back, same code and inputs") because the positions they read had not changed. After `tools/found_refresh.sh` in
the worktree (found.json left uncommitted), the preview bakes the real layout.

Owned paths: tools/preview_bake.sh, bake/release.sh (trial path), bake/spaces.py.

## Acceptance

- A preview of a branch whose layout_hand.json moves world rooms bakes the land at the moved places: the found refresh
  into the preview's scratch copy (never the worktree's tracked found.json), or the land reads bake_input.json.
- Or, at least, preview_bake refuses with a clear message when found.json is stale against the branch's layers.
- A rule, not a case: no preview can bake world rooms at positions other than the client's (contract check).

## Validation

Preview a one-room hand move; the preview's surface.json plate centre equals the hand position; quick_gate.

## Decisions and evidence

Coordinator, 2026-11-16: takes the fix together with the preview-yield change. Evidence: arch
storage/tmp/preview-indemma-scary (world.json spaces_from, surface.json plates) of MAPEDIT.850's preview, 2026-11-16.

## Handoff / resume

Updated: 2026-11-16 CET
Commit: none
Implemented: nothing
Validation: none
Next action: decide refresh-into-scratch vs refuse; implement in preview_bake.sh
Blockers / unverified: whether other trial paths (quick_gate --auto) share the gap
