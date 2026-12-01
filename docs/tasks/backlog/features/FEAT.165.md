---
id: "FEAT.165"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
legacy_id: "FEAT.165"
owner: "unassigned"
---

# FEAT.165 — Editor preview of a height statement before the bake

Area: editor (src/features/edit, OpsHeights), world drawing
Depends on: none
Owner: unassigned
Branch / worktree: none

## Goal and scope

The user, 2026-10-30: "Why not just raise a 'square' to show, this it will move by that much?" Not needed now: "this is
not necessary right now. I barely ever edit things lately, I send stuff to you."

Today a height statement written in the editor (`mheight above B [by U]`, `level B`, `at U`; `OpsHeights` into
`data/overlays/heights_hand.json`) changes nothing in the game until the next release bake re-solves the world (about 11
minutes plus the store push, landing and import). The room panel only says "needs bake".

Build: in the editor, every statement that `data/world/heights.json` `statements` does not have yet is drawn as a
provisional lift: the room's floor raised (or lowered) by the stated amount, with a small blended bump of land round it
(a cell or two), marked provisional (editor only, never in play mode). The next bake's result replaces it.

## Acceptance

- After `mheight at U` (or above/level) the room's floor stands at the stated height at once in the editor, with the land
  round it blended, and a provisional mark; nothing changes in play mode or in any baked file.
- When a bake has seen the statement, the preview is gone and the baked land is drawn.

## Validation

A smoke: a statement not in heights.json gives the previewed floor height; one in heights.json gives none.

## Decisions and evidence

- Approximate by design: the real bake also reshapes the slopes and neighbours (the room-heights solve chains along
  exits). See FEAT.163 for baking only what changed.

## Handoff / resume

Updated: 2026-10-30 (Europe/Berlin)
Commit: none
