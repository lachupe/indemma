---
id: "FEAT.20"
kind: "feature"
status: "done"
priority: "P2"
area: "interface"
legacy_id: "FEAT.20"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1302-1303"
closed: "2026-10-17"
---

# FEAT.20 Effect tooltips in the avatar bars and notifications

## Current triage

Newest user request: effect explanations in bars and notifications; outstanding.

Evidence: ["TODO.md:1302 (live snapshot 2026-10-12)"]

## Closing evidence

Closed 2026-10-17 (ticket review): tooltips exist for both asked places.
- Unit frame / avatar bars: `src/runtime/hud/effects_strip.gd` sets `tooltip_text` on spell buttons (`affects.tooltip_of(effect)`, ~463) and trouble cells (~481); `src/runtime/hud/character_effects.gd` does the same for spells (~112) and troubles (~107, `trouble["tooltip"]`).
- Notifications: `src/runtime/hud/effect_notices.gd` `_get_tooltip()` returns `affects.tooltip_of(name, entry)` for the notice under the pointer.
- Fixed the stale "No tooltips" header comment in `effects_strip.gd`. Not verified visually.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1302–1303

- **FEAT.20 Effect tooltips in the avatar bars and notifications** *user requested*. Add tooltips explaining
  effects both in the avatar bars area and on effect notifications.
