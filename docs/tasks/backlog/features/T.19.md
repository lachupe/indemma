---
id: "T.19"
kind: "feature"
status: "superseded"
priority: "P2"
area: "tests/tooling"
legacy_id: "T.19"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5946-5966"
closed: "2026-10-29"
---

# T.19 The test audit's leftovers (pins and goldens)

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5946–5966

- **T.19 The test audit's leftovers (pins and goldens)** (F M · U M · I M · C S) *the test audit of 2026-10-08, the
  "pins" branch*. Done there: one Pandora test with a case an area; the raised rooms and the rooms' props as golden
  records (tests/golden.gd, `tests/accept_golden.sh name_smoke "why"`); the architecture test names file:line and the
  allowlist's line. Left:
  (a) tests/ledge_smoke.gd `placed_climbs == 12 and hand_climbs == 2` (another session had the file): count nothing by
  hand; for every `climb` of the three layers hold that the layout made it a ledge, or a slope where its rise is under
  RoomWays.ledge_kind_for()'s, and that no other room has one, naming the rooms.
  (b) tests/tiers.txt: `pandora_outside_rooms_smoke map` is `pandora_areas_smoke map` now.
  (c) The pins left as they are, each with what would end the hand work: tests/local_spaces_smoke.gd's Hobbiton table
  and small street (:1744-1770; the user's hand layout: a golden of the seven miniatures' boxes), its Bree `== 191`,
  `components == 35` and the 25-row float table (:1477-1573; goldens too); tests/big_places_smoke.gd's 152 / 152 / 80
  / 1372 (hold `members.size()` against the layer or the found layer's own count, as Moria's is against Pandora's);
  tests/world_surface_smoke.gd's LAID_CELLS and AWAITING_BAKE (read them from data/world/bake.json's stamp, so a
  bake updates them); tests/collector_perf_smoke.gd's two digests and tests/ground_model_fixture_smoke.gd's ten md5
  (fixture maps: leave, they are specifications); tests/waterfront_smoke.gd's room lists (leave: four days old).
  (d) tests/side_kinds_smoke.gd holds three sides the readings give a kind and the game draws otherwise (brush and bank
  drawn as thorns, a cliff as plain rock): why is not looked into.
  (e) The accept's rule is a rule, not a check: nothing fails a commit that changes tests/golden/ beside other files.
  The adviser's objection stands for the user: a separate accept commit leaves the commit before it red (bisect), and
  a squash removes the separation; the alternative is the golden in the data's own commit with a `Golden: why` trailer.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.134 drafts (TEST.1-18); T.12 = pick_tests, T.15 = TEST.6/8, T.19 = TEST.7
