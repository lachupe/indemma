---
id: "FEAT.501"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "870c7c74e66e 2026-12-04"
asked_user: "2026-12-08 870c7c74e66e 8a2698e993db282a the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
---

# FEAT.501 — Minimap: exits between rooms drawn as yellow lines, as MMapper and the normal view draw them
## Goal and scope

The user, 2026-12-04, live: "For the minimap a remark - use yellow lines, the same as mmapper and we use for the normal
view". Asked which lines: "Exits between rooms". The minimap (src/runtime/hud/minimap.gd) draws rooms as squares with
roads (map_road, tan), walls and one-ways (map_one_way); the exits between rooms take MMapper's yellow, the same colour
the normal view uses for them.

Fact and owner: the minimap's exit colour: a palette token (data/ui/themes/*.json, map_*), read by Minimap.ink(); the
normal view's exit colour is the source to match (find its token; one token for both, not a copy).

## Acceptance

- Exits between rooms on the minimap are yellow lines, the normal view's colour, from one palette token.

## Validation

minimap smoke; the user's look.

## Handoff / resume

Updated: 2026-12-04 CET

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture at all: the minimap's exits between rooms in yellow are not shown (the batch's orbit captures carry no HUD)
Missing view: HUD capture with the minimap open over a few connected rooms (a town crossing), the exit lines between rooms yellow, beside the normal view's exit lines in the same picture for the colour match

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no: no picture at all (FEAT.501/ holds only ticket.md; the '#hud show' capture needs a room and none was given), so the minimap's exit lines are not visible anywhere
Missing view: HUD capture (#hud show) in daylight at a town crossing with several connected rooms (e.g. a Bree crossing), minimap open, its exit lines between rooms visibly yellow, and the normal view's yellow exit lines in the same picture for the colour match
