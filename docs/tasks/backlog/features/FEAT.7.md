---
id: "FEAT.7"
kind: "feature"
status: "superseded"
priority: "P2"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.7"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1052-1061"
closed: "2026-11-18"
---

# FEAT.7 Meshy ruins and castles as instance entrances

## Current triage

Entrance models landed; front orientation, sizes, ruin classification and presentation remain unresolved.

Evidence: ["TODO.md:1052 (live snapshot 2026-10-12)"]

## The user, 2026-10-17

- "We are redoing the whole way terrain is being rendered right now, on the other machine ... entrances heights are being redone." On hold here: the other machine's terrain rework owns it; do not start work on this ticket from this side until that lands.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1052–1061

- **FEAT.7 Meshy ruins and castles as instance entrances** (F M · U M · I M · C M) *the user, 2026-10-07*: "Some of the
  stair have passageway, it might be a great instance entrance, into some ruins. Also there is a broken castle set, which
  may be used as castles and towers instance entrances". Landed 2026-10-07 (CHANGELOG, folded in by f6e17a94;
  src/runtime/rooms/entrance_models.gd, entrance_models_smoke in the fast tier):
  Landed 2026-10-07 (entrance_models.gd; the castle's tower for every tower that is neither dark nor a lighthouse, the user, 2026-10-07); history in docs/history/todo-done-2026-10.md
  the counts were not taken again after 06fb5b89). Not seen in a picture yet. A dark tower keeps its own built shape:
  the bigger one the user asked for is MAPEDIT.16's item 2.
  - Open questions: are the castle pieces' fronts (assumed +Z) and the models' sizes right in play; is a ruin read only from names (its own, its
    entrance's, its anchor's) too narrow -- descriptions gave false ruins (an inn, a field by a crumbling wall)?

## Closed 2026-11-17: merged into FEAT.96

The user, 2026-11-17: "combine existing tickets, no need to create new ones. May be merge the descriptions." and, on the proposal to close the outdated ones, "Yes, do both".
The request words are copied verbatim into FEAT.96 (section "Merged in 2026-11-17: FEAT.7 ..."); this record is kept as evidence, status superseded by FEAT.96.
