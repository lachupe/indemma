---
id: "G.2"
kind: "feature"
status: "superseded"
priority: "P2"
area: "Gameplay needs from the logs"
legacy_id: "G.2"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4606-4610"
---

# G.2 Learn door names in play

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4606–4610

- **G.2 Learn door names in play** (F M · U L · I H · C M), MMapper plus the client. When a door
  name is missing or wrong ("You don't see any thinbranches here.", `bubby.txt`), record the name
  MUME gives in `look <dir>`, in its door messages and in successful door commands, and keep it as
  an overlay line with its origin, or as an MMapper map edit. Nineteen log names are in neither
  map (`oakendoor`, `wolfgate`, `portcullis`, `icedoor`, ...) *live*.

## Note, 2026-10-15

The user, 2026-10-15: door handling needs adjusting to MMapper: $door should come from MMapper's door names
for the exits of the current room rather than being typed. Open question: how to work doors without a numpad.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
