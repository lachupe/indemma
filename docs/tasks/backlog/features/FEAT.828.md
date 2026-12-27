---
id: "FEAT.828"
kind: "feature"
status: "open"
priority: "P1"
track: "Hardening"
area: "feature"
renamed_from: []
owner: "Communications window can be moved"
verification: {"scenario": "Pinned Communications stays through Escape and a restart, half transparent at its place"}
topic_plan: "self"
fast_check: "comms_window_move_smoke"
deep_check: "landing gate"
stage: "handed-over"
branch: "feat/comms-see-through-1227b@a293b43d11e63caafdd8ed1d1763863abe4ba4c2"
worktree: "comms-1227b"
stage_note: "In feat/comms-see-through-1227b, gate 92 of 92 at a293b43d11."
assignment: {"session": "92ee9db9-4e55-42f1-beaa-d2be05120150", "name": "Communications window can be moved", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "comms-1227b", "branch": "feat/comms-see-through-1227b@a293b43d11e63caafdd8ed1d1763863abe4ba4c2", "started": "2026-12-27T19:18:08Z"}
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "92ee9db9-4e55-42f1-beaa-d2be05120150", "Communications window", "Communications window can be moved"]
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "claude-opus-5-6", "day": "2026-12-27", "sha": "a293b43d11e6", "verdict": "land", "check": ["comms_pin_smoke", "comms_look_smoke", "comms_window_move_smoke"], "source": "side-session-notes/review-feat-828-a293b43d11.md", "topic": {}, "recorded_by": "92ee9db9-4e55-42f1-beaa-d2be05120150"}
---

# FEAT.828 — Communications can stay on screen, half transparent, where the player puts it
## Goal and scope

Request (the user, 2026-12-27, passing on another player's suggestion): "make comms panel possible to set it "permanent", place somewhere as half transparent."

The user, 2026-12-27, after seeing the pictures of the pinned and the unpinned window: "Not quite, make it all configurable via a gear settings bar. transparent or not, borders or not, title remove or not, ornament, remove or not. With timestamp? How do we do it? hold ctrl? Also, keep the colours of the tells, narrates etc. And keep the selection as it is, where you click on what you want to see below."

Outcome: the player pins Communications: it stays where they put it, half transparent, while they play.

## Acceptance

- A pin on the window's head turns it on and off; pinned state, place and size are kept between starts.
- Pinned: Escape and Close dialog pass it by, it takes no key focus until its reply line is clicked, and it is half transparent with readable text; under the pointer it is solid.
- Unpinned it behaves as now.
- The channel buttons stay visible and clickable while pinned, as in the normal window; the reply line may fold away until the pointer is over the window.
- Every line keeps its channel's colour, pinned or not.
- The gear opens a small bar in the window: transparent, borders, title and ornament on or off (the pinned window), timestamps Always, While Ctrl is held or Never (both). The server's channel settings are reached from it. As shipped: all on, timestamps Always.
- With the title off the window can still be moved, unpinned and its gear reached: under the pointer the head comes back, and the lines do not jump.
- The switches are kept between starts, and each is a command.

## Validation

A smoke: pin, Escape, restart, unpin; a picture for the user before it lands (first visible change).

## Decisions and evidence

Builds on FIX.2072 (the window moves), branch fix/comms-window-moves-1227. The switches, their shipped values and which window they apply to are the Live session bugs session's reading of the user's words of 2026-12-27; the user sees pictures of them before it lands. The folding of the reply line and "solid under the pointer" are the session's choice, easy to change.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FIX.2072, on top of its branch
Blockers / unverified: none

## Independent review 2026-12-27 · 056d7fdceca4 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 056d7fdceca4
- verdict: land
- check: comms_pin_smoke, comms_look_smoke, comms_window_move_smoke
- remaining: User look at pinned_comms pictures (first visible change); run settings_sections_smoke + full landing gate after merging onto e724f61da4; minor non-blocking nit: _in_use() returning true when hidden causes a 1-frame solid/flaps flash on open() and Ctrl rebuilds while hidden
- source: <storage>/reviews-1227/review-feat-828-and-joint.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## The user's word

2026-12-27, on the three pictures of 056d7fdcec (pinned, pinned bare, settings bar), asked whether the window goes in as they show: "Yes, take it in". It lands after integration/client-fixes-1227b.

## Independent review 2026-12-27 · a293b43d11e6 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- day: 2026-12-27
- sha: a293b43d11e6
- verdict: land
- check: comms_window_move_smoke
- source: side-session-notes/review-feat-828-a293b43d11.md
- recorded_by: 92ee9db9-4e55-42f1-beaa-d2be05120150

## Independent review 2026-12-27 · a293b43d11e6 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: claude-opus-5-6
- day: 2026-12-27
- sha: a293b43d11e6
- verdict: land
- check: comms_pin_smoke, comms_look_smoke, comms_window_move_smoke
- source: side-session-notes/review-feat-828-a293b43d11.md
- recorded_by: 92ee9db9-4e55-42f1-beaa-d2be05120150
