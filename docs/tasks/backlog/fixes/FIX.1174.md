---
id: "FIX.1174"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No interior walls visible from the street before entry or after exit", "scenario": "Interior walls appear on entry and remain available between rooms"}
topic_plan: "self"
fast_check: "Inspect actual interior wall visibility outside, inside and back outside in space_shell_smoke"
deep_check: "Check fading, reload and a second model-covered miniature with a visible street wall"
---

# FIX.1174 — Hide miniature interior walls outside, reveal on entry and hide again on exit
## Goal and scope

User clarification, 2026-12-15, on the street view from the Sign of the Prancing Pony Inn 117078

> One bug is that the walls should not be drawn until you enter the miniature.

## Covers

| Report | Evidence |
| --- | --- |
| FIX.1172, Pony street view, request 58af840149f616f500ed6ef091120bc2 | “And i also just realized that the WALLS around the pony inn are the walls of the INNER ROOMS. This broke down some time ago.” |

## Findings (2026-12-16, mume-b3, on origin/main 6dc2b9d99d and its bake)

A probe (headless, full map) listed every visible GeometryInstance3D within 4 units of a shelled miniature's model, outside the model,
from the street, inside and back on the street, for the Pony (117078 / 117079) and the Bree gate tower (120219 / 117641):

- From outside, nothing of the inner rooms draws round either model on today's bake: only the street's own lamp and props, a
  neighbour's roof and ground, and a SideDraw bank tile west of the Pony. The user's picture (timber wall pieces along the Pony's
  street front, outside the model) came from their install's older bake; it does not reproduce on main.
- Inside, NO wall of the miniature's rooms draws either: the room views hold empty wall holders (unnamed Node3D groups), props and a
  door leaf. The second half of the acceptance ("entering reveals the interior walls") fails today.
- The rooms' sides are not the room views' to draw. The bake lays an in-place miniature's own sides at the room's scale
  (bake/side_pieces/side_miniature.py own_side(), side_small.py), and SideDraw's window-level tiles draw them, apart from
  LocalSpaceRoot.apply_shell()'s room-view toggle. Rooms under a building model are side_small.model_rooms() "building" rows, held
  by the model (hold_proofs "model", TAKEN_OFF with the body inside), so with the model on nothing is laid for them, and with it off
  nothing either. A fix makes one owner show those sides exactly while the body is under the shell: the bake lays them (held, not
  dropped) and the game's SideDraw pieces of a shelled space follow LocalSpaceRoot.under_shell(), or the room views draw them.
  Decide which with tools/facts.py who on the side's owner (FIX.793's one owner per stretch) before writing.
- Probe: tests/probe_1174.gd in the worktree of fix/1174-miniature-walls (untracked; run with tests/run_all.sh probe_1174). The
  check for the smoke: the same listing as assertions in space_shell_smoke (guard tower and decaying tower; the Pony leaves miniatures
  with FIX.1172).

## Request picture

<keep>/finds/request-pictures/FIX.1174.webp

## Acceptance

- Outside a miniature covered by a building model, no interior wall draws, including when the camera fades the model. The entrance, exterior model and adjacent street walls retain their normal behaviour.
- Entering reveals the interior walls. Moving between rooms keeps them available. Returning outside hides them again, including after reload.
- Prove this with the Pony before conversion and retain coverage on another miniature. Converting the Pony to town scale cannot resolve this ticket.

## Investigation

LocalSpaceRoot.apply_shell in src/runtime/world/local_space_root.gd already toggles room views based on under_shell. The street screenshot shows extra walls. Identify the actual geometry and its owner before changing anything. Check for geometry rendered independently of the room view and for later visibility changes. Preserve ordinary unshelled buildings.

## Validation

Extend space_shell_smoke to observe the rendered wall geometry through the full transition. Its current room visibility assertions alone cannot rule out a separately drawn wall. Compare street, inside and return captures at the same camera angle, then repeat on a retained miniature.

Capture rooms: 117078 117079 117610
