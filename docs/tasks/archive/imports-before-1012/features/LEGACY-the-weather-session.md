---
id: "LEGACY-the-weather-session"
kind: "feature"
status: "done"
priority: "P2"
area: "Decisions waiting for the user"
legacy_id: "LEGACY-the-weather-session"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6858-6859"
---

# The weather session:

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6858–6859

- **The weather session:** the seasons' material key, the weather line, the old `weather_line`
  stub [W].

## Wrap-up 2026-10-25

The user, 2026-10-25: "Are all topics from the cleanup closed? Wrap up, i guess and close". Every item of this bundle was checked against the records and the code on main; each is mapped below to a standalone record (its status in brackets), to work already done, or to an obsolete line. The bundle is closed; the work lives on in the records.

| Item | Result |
| --- | --- |
| The seasons' material key [W] | record 4.8 (needs-review) |
| The weather line [W] | record 10.7 (needs-review) |
| The old `weather_line` stub [W] | record 10.7 (needs-review); the `weather_line` signal in src/runtime/session/weather_state.gd is live (counted and shown), only the panel line is open |
