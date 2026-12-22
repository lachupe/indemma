---
id: "FEAT.21"
kind: "feature"
status: "done"
priority: "P2"
area: "interface"
legacy_id: "FEAT.21"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1304-1305"
closed: "2026-10-17"
---

# FEAT.21 Strong damage messages on the combat screen

## Current triage

Newest user request: significant damage messages in combat HUD; links important Log/screen routing 9.7b.

Evidence: ["TODO.md:1304 (live snapshot 2026-10-12)"]

## Closing evidence

Closed 2026-10-17 (ticket review): the mechanism and the default rules exist.
- `src/runtime/app/session_controller.gd` `on_log_line()` floats lines routed `screen` over the world (`tests/log_hookup_smoke.gd` covers a screen-routed line).
- MMapper's shipped defaults route MUME's strong-damage lines to `screen`: `src/resources/log/rules.json` `d.t.g0018` ("That really HURT!") and `d.t.g0994` ("<N>! That really HURT!"), priority 3, route screen (51 screen-routed defaults in all); spec example `d.hurt` at spec 37.2.
- No code change was needed here. Not verified against a live MUME session.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1304–1305

- **FEAT.21 Strong damage messages on the combat screen** *user requested; see also 9.7b*. Show
  “That really HURT!” and similar important damage messages as part of the on-screen combat presentation.
