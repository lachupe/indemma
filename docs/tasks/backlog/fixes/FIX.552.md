---
id: "FIX.552"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-20"
---

# FIX.552 — Trees vanish when zooming out in third person: no tree is hidden by the camera's distance
## Goal and scope

The user (2026-11-17, room 11836): "Forest north of 11836 reacts on a dial in a very jumpy manner. Suddenly big trees disappear and you see very small ones."
And later, room 8344: "Trees, for example right now at 8344, swap real hard. There is a huge tree, two more zoom outs and the tree disappears and becomes a small leveled forest."

Cause: side trees (src/runtime/world/side_draw.gd, TREE_RANGE 120) and the filler's layers (src/runtime/world/map_filler.gd,
visibility_range_end = reach) were hidden by distance from the camera; in third person the camera stands further behind the figure the
more it is zoomed out, so zooming out removed full-size trees at once. No tree has a visibility range now.
Cost stays bounded: filler chunks (MapFiller.build_near) and side tiles (SideDraw.build_near) are built within the tier's reach of the
figure and freed once well past it, so the amount drawn is limited by distance from the figure, not the camera.
The mismatch of full-size trees among dial-shrunk ones is FEAT.296.

## Acceptance

- Zooming out in third person at 8344 and north of 11836 keeps the big trees at every zoom.
- tests/filler_dial_smoke.gd forbids any visibility range on dial trees, filler layers and side trees.

## Validation

Zoom series pictures at 8344 and 11836; tools/quick_gate.sh; tools/handover_check.sh.

## Decisions and evidence

Pictures under storage/dial-jump/raw-fixed-8344 and raw-fixed-11836.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Acceptance 2026-11-20: done

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Still vanish a bit, but its better
