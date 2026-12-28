---
id: "FIX.2180"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "hud_palette_smoke: an unticked menu entry shows a light box or ring"}
topic_plan: "self"
fast_check: "hud_palette_smoke"
deep_check: "picture of the eye menu"
implementers: ["f4f9633d-52e8-5090-b45b-3bb6686d665e"]
landed: "b45900f35b38 2026-12-28"
landed_work: "bbb61a8d0125"
review: {"reviewer": "indemma-reviewer (sharing-1228)", "model": "opus", "day": "2026-12-28", "sha": "bbb61a8d0125", "verdict": "land", "check": ["hud_palette_smoke"], "source": "<storage>/topics/sharing-1228/review-fix-2180.md", "topic": {}, "recorded_by": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "landed": "b45900f35b38 2026-12-28"}
closed: "2026-12-28"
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
