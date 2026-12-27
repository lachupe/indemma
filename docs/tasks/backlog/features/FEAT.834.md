---
id: "FEAT.834"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "01a2b484-7cd8-7d62-942e-dcd483625d8a"
verification: {"visual": "The western tower and its covered balcony are distinct from nearby houses", "scenario": "Climb and descend the tower without blocking the entrance"}
topic_plan: "docs/plan/bree-art.md"
fast_check: "Check both rooms have one matching crown and clear openings"
deep_check: "Inspect from garden, road and balcony and check neighbour and cutaways"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a"]
stage: "handed-over"
branch: "feat/bree-sorcerer-1227@d4baa6c25d"
worktree: "mume3d-bree-sorcerer-1227"
stage_note: "Both reviews cleared. Three miniature distances regenerated at unchanged bounds. Gate HOLD pending matching rented packs or release gate. Check garden, road and balcony."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "machine": "archalpha", "worktree": "mume3d-bree-sorcerer-1227", "branch": "feat/bree-sorcerer-1227@d4baa6c25d", "started": "2026-12-27T17:48:51Z"}
---

# FEAT.834 — Bree western hill — give the Sorcerer’s Stone Tower and its covered balcony a landmark silhouette
## Goal and scope

27 Dec 2026, user on the missing western skyline landmark
“But whyyy?
This is obviously one of the highlights of the city. Mage tower, may be also armourer and weaponsmith”

The tower is part of FEAT.633. Follow the city house kit plan, the room readings for 117694 and 117695 and the existing Bree crown owner tools/house_lab/bree_crowns.py. Keep the two floors stacked at 4.7 and 9 m. The two shops are a separate inspection.

## Acceptance

- Give the tower a distinct silhouette above the hill, with a five-foot stone base, timber frame, arched east approach, covered balcony and west railing. Check it from the garden and the road.
- Retain the single shared footprint, both exits and upper landing. Keep the neighbour 117690 and east guard tower independent. No extra generic roof, blocked stair or cutaway regression.

## Validation

Check generated membership and roof ownership with test_house_drawers_ratchet and small_town_smoke. Inspect the garden 117668, road 117091 and balcony in game.

## Decisions and evidence

Both rooms were on SKIP_ANCHORS since d801ec83fd. The balcony belongs to the same tower.
Capture rooms: 117668, 117091, 117695

## Note 2026-12-27

Tower, shared two-floor lid, west rail preservation at 483991135e. Two independent reviews cleared. Regeneration, targeted tests and captures pending end of nb3 freeze. Instructions in storage/topics/feat-633/rivendell-finish-1227/sorcerer.md. Design elevations in private knowledge fd66bbf.

## Note 2026-12-27

Landing check PASSED in 464 s at d4baa6c25d, all four Python tower tests passed. Named small_town_smoke ran 48 checks, only failure 117690 (FIX.2104, separately parked on main). See storage/rented/results/feat-bree-sorcerer-1227-1227-190358-1375190/tests/small_town_smoke.log.

## Note 2026-12-27

Pushed fit correction f0408cdbf1 on feat/bree-sorcerer-1227. Balcony posts seat independently and north corner clears neighbour. 34 framing/crown + 16 miniature/regeneration checks passed. Earlier landing gate was for d4baa6c25d only. Held for user release direction.
