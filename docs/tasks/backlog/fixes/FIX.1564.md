---
id: "FIX.1564"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Laptops mume3d main sync"
review: {"reviewer": "fresh subagent a3e8ba589d319e64c", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "bcfa547739ae", "verdict": "land", "check": ["prop_prefabs_smoke"], "source": "review hand-back in the session of 2026-12-23, re-judged at the tip", "topic": {}, "recorded_by": "1f10acee-1e61-4d44-8c73-c32b8deb5c17"}
verification: {"scenario": "PropsAhead over the full map logs no 'Parameter material is null' and the ore veins keep their tint"}
topic_plan: "self"
fast_check: "prop_prefabs_smoke"
deep_check: "PropsAhead over the full map"
implementers: ["1f10acee-1e61-4d44-8c73-c32b8deb5c17", "Laptops mume3d main sync"]
stage: "baking"
branch: "fix/bree-houses-1223"
worktree: "mume3d"
stage_note: "package nb031f"
assignment: {"session": "1f10acee-1e61-4d44-8c73-c32b8deb5c17", "name": "Laptops mume3d main sync", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/bree-houses-1223", "started": "2026-12-23T14:12:50Z"}
---

# FIX.1564 — A tinted ore prop freed before it was drawn prints 'Parameter material is null'
## Goal and scope

Request: the user, 2026-12-23, pasted twenty lines `ERROR: Parameter "material" is null.` from `PropsAhead.prepare_some()` (laptop start 13:46:43, all at 13:51:24): "Fix all of them".
Cause (probe on arch): the five tinted ore looks (crystals:copper, gold, golden, iron, mithril). `RoomObjectView.stand_model()` duplicated the material per prop as a surface override;
a prop made ahead is freed undrawn, its override goes before its instance, and freeing the instance makes the renderer read the freed material.
Fact and owner: tinted twins of a plain material, `MaterialLibrary.darkened()`.

## Acceptance

- PropsAhead over the full map prints no such line; the ore veins keep their tint.

## Validation

Fast: prop_prefabs_smoke `check_tints()`.

## Independent review 2026-12-23 · bcfa547739ae · fresh subagent a3e8ba589d319e64c

- reviewer: fresh subagent a3e8ba589d319e64c
- model: Claude Sonnet
- day: 2026-12-23
- sha: bcfa547739ae
- verdict: land
- check: prop_prefabs_smoke
- source: review hand-back in the session of 2026-12-23, re-judged at the tip
- recorded_by: 1f10acee-1e61-4d44-8c73-c32b8deb5c17
