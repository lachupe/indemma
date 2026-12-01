---
id: "G.4"
kind: "feature"
status: "superseded"
priority: "P2"
area: "Gameplay needs from the logs"
legacy_id: "G.4"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4618-4630"
---

# G.4 Flee risk on the exits

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4618–4630

- **G.4 Flee risk on the exits** (F M · U M · I H · C M). Flight goes a random way: 2,781 flees and
  1,001 "PANIC! You couldn't escape!". Players fled into a dead end (`dt_fuc~1.txt`), a hostile
  inn (`from.elvenrunes/woland.dies.caravan.txt`), a river (`EPriest_Drowned.txt`) and a pool under
  a bridge (`Moria_drown.txt`), or were stopped by a guard (`sardo.txt`). While fighting, mark
  each exit that is closed, blocked, GUARDED, FALL, CLIMB, water, no-ride or a dead end, and show
  the moves left against what the way out costs ("You are too exhausted.", 37 times in
  `Icedoor_fight.txt`). This is a mark on the exits in the 3D view, not on the minimap.
  The reading built 2026-10-04 (`FleeRisk`, tests/flee_risk_smoke.gd); history in docs/history/todo-done-2026-10.md.
  end (tests/flee_risk_smoke.gd). **The mark built 2026-10-04** (the user: "Mark on exits, I look live"; CHANGELOG):
  FleeMarks (src/runtime/world/flee_marks.gd) stands a small plate of those words, a Nameplate in a muted warm colour, over
  each risky doorway of the body's room while the character fights, and none outside a fight; ", few moves" is added
  when the moves are under a quarter (MUME tells no exact cost of a way, so nothing finer is compared). Not seen
  rendered: the user judges it in play.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
