---
id: "FIX.2180"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "f4f9633d-52e8-5090-b45b-3bb6686d665e"
verification: {"test": "hud_palette_smoke: an unticked menu entry shows a light box or ring"}
topic_plan: "self"
fast_check: "hud_palette_smoke"
deep_check: "picture of the eye menu"
review: {"reviewer": "indemma-reviewer (sharing-1228)", "model": "opus", "day": "2026-12-28", "sha": "bbb61a8d0125", "verdict": "land", "check": ["hud_palette_smoke"], "source": "<storage>/topics/sharing-1228/review-fix-2180.md", "topic": {}, "recorded_by": "f4f9633d-52e8-5090-b45b-3bb6686d665e"}
implementers: ["f4f9633d-52e8-5090-b45b-3bb6686d665e"]
stage: "handed-over"
branch: "fix/menu-unticked-1228"
worktree: "mume3d-menu-tick"
stage_note: "PLEASE LAND @ bbb61a8d01: gate and review green, 2026-12-28."
assignment: {"session": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "name": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "machine": "archalpha", "worktree": "mume3d-menu-tick", "branch": "fix/menu-unticked-1228", "started": "2026-12-28T13:42:44Z"}
---

# FIX.2180 — An unticked box or ring in a dropdown menu cannot be seen
## Goal and scope

Seen on the pictures of FEAT.865 (Improvement session, 2026-12-28): in a dropdown menu an entry that is off shows no box, because Godot's own dark mark lies on our dark ground. All menus of the client have it.

## Acceptance

- An unticked entry of a dropdown menu shows an empty light box.
- An unpicked entry of a menu with one choice of several shows an empty light ring.

## Validation

- `hud_palette_smoke`: the theme gives a menu's unticked entries the light box and ring, equal to what `UiTheme` draws.
- Follow-up look: the eye menu with auto-examine off, picture from the rented machine.

## Handoff / resume

Implemented: `UiTheme` and `assets/ui/hud_theme.tres`, branch fix/menu-unticked-1228.

## Independent review 2026-12-28 · bbb61a8d0125 · indemma-reviewer (sharing-1228)

- reviewer: indemma-reviewer (sharing-1228)
- model: opus
- day: 2026-12-28
- sha: bbb61a8d0125
- verdict: land
- check: hud_palette_smoke
- source: <storage>/topics/sharing-1228/review-fix-2180.md
- recorded_by: f4f9633d-52e8-5090-b45b-3bb6686d665e
