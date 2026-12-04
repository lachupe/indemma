---
id: "FEAT.501"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Release build"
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
