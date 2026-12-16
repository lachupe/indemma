---
id: "FEAT.651"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"judgement": "The user chooses to shrink or retire Fornost_Tile.glb", "scenario": "The release set's video total falls by the file's size or the file is a normal size"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "tools/asset_list.py and the release set check before and after"
deep_check: "None: no room places the file"
---

# FEAT.651 — Fornost_Tile.glb takes 235 MB of video memory and is placed nowhere: shrink or retire
## Goal and scope

Request: the user, 2026-12-16: "Slow loading of the walls is still an immense issue. And sometimes models." and "Kits, walls, some of the most used models should be preloaded always. Before we release the game as "ready to be played"." The proposal naming this ticket was accepted: "Sounds good, file tickets (see new methods), start first tickets". All four quotes: [the plan](../../../plan/loading-track.md).
Outcome: `props/meshy-icons/Fornost_Tile.glb` costs 235 MB of video memory alone (the largest single file in the
study) and no room places it. Either shrink it to a normal model size (indemma-fix-models) or retire it
(indemma-manage-assets). Which one is the user's choice.
Depends on: none.
Constraints: ADR 0404 (the models cache), the asset catalogues.

Fact and owner: the release set and catalogues (indemma-manage-assets).

## Acceptance

- The release set's video total falls by the file's size, or the file is a normal size (a few MB), with its use recorded.
- No room loses a model.

## Validation

- Fast: `tools/asset_list.py` before and after; `test_release_closure.py`.
- Deep: none needed; no room places the file.

## Question for the user

- Fornost_Tile.glb is a big model placed in no room. Shrink it to a normal size and keep it for later use (recommended),
  or retire it?

## Decisions and evidence

- Study section 1: 235 MB video, 0 placements. Asked nothing yet, by the proposal's word: the choice is the user's.

## Handoff / resume

Updated: 2026-12-16 (CET)
Commit: ticket only (records/loading-1216)
Implemented: nothing yet
Validation: none
Next action: the user's answer
Blockers / unverified: the user's choice
