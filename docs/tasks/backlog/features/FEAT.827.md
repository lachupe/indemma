---
id: "FEAT.827"
kind: "feature"
status: "open"
priority: "P1"
track: "Hardening"
area: "feature"
renamed_from: []
owner: "Group cards moved and arranged with the mouse"
requests: ["5015c014c1521aeaed9b78d79735e494"]
verification: {"test": "group_cards_drag_smoke"}
topic_plan: "self"
fast_check: "group_cards_drag_smoke"
deep_check: "group_view, group_frames, group_window, window_move_resize, hud_track2, badges and follower_frames smokes: the callers of the cards, the order and the kept places"
stage: "in-progress"
branch: "feat/group-cards-drag-1227"
worktree: "intelligent-stonebraker-6319f5"
assignment: {"session": "da6c685c-74be-4dab-a251-9e3d99c6e29e", "name": "Group cards moved and arranged with the mouse", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "intelligent-stonebraker-6319f5", "branch": "feat/group-cards-drag-1227", "started": "2026-12-27T12:52:02Z"}
implementers: ["Group cards moved and arranged with the mouse", "da6c685c-74be-4dab-a251-9e3d99c6e29e"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "ce390af71de1", "verdict": "land", "check": ["group_cards_drag_smoke", "badges_smoke", "group_frames_smoke", "architecture_smoke"], "source": "<storage>/reviews-1227/review-feat827-and-joint.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FEAT.827 — Group member cards are moved and arranged with the mouse
## Goal and scope

Request (the user, in game, 2026-12-27): "Allow moving and arranging group memeber bz mouse move"
Outcome: the player drags the group cards where they want them and changes their order.

## Acceptance

- Dragging moves the block of cards, and a card dropped on another place in the block changes the order; both are kept between starts, with a reset.

## Validation

`tests/group_cards_drag_smoke.gd` (`group_cards_drag_smoke`): real mouse events drag the block, drop a card on another card's place, read both
back as the next start does, reset them, and a plain click and a double click still pick and assist.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/5015c014c1521aeaed9b78d79735e494.webp`. FEAT.492 has the Group window's own settings for the place and size of the cards.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Independent review 2026-12-27 · ce390af71de1 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: ce390af71de1
- verdict: land
- check: group_cards_drag_smoke, badges_smoke, group_frames_smoke, architecture_smoke
- source: <storage>/reviews-1227/review-feat827-and-joint.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
