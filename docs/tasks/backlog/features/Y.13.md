---
id: "Y.13"
kind: "feature"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "Y.13"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5640-5662"
closed: "2026-10-29"
---

# Y.13 New prop kinds

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5640–5662

- **Y.13 New prop kinds** (2.8; M; low-medium): corpses, nests, roots, pools, ropes. Approved (the user, 2026-10-04:
  where the fit is not perfect, a list to generate with Meshy later, with placement, colour tone, culture).
Built 2026-10-04/05/10 (branches y13-new-props, y13-hut-frontage, readings-p5-built): seven new prop kinds, hut frontage and barn/stable/house frontage written by tools/readings_props.py; poor fits listed in docs/meshy-generation-list.md; all unseen (nothing rendered); history in docs/history/todo-done-2026-10.md
  Open questions: the look of the seven stand-ins waits for a live look or an off-screen capture; which Meshy entries
  to generate, and whether a hut seen beside a room becomes a frontage piece.
  **The user, 2026-10-04:** "Yes, if the fit is not perfect, make a LIST of things to generte with meshy later, prepare a
  file with as much description as possible for such an object. placement, color tone, culture etc etc" (built, above).
  **The user, 2026-10-04 (later):** huts seen beside a room become frontage pieces along its side (culture by region, no
  mannish huts in elven places). Meshy: "I've found mumedb.org. Another agent is currently downloading the whole DB,
  but we will have a great mobs descriptions! So, collect names of bad mobs and models, important items (armour and
  weapons, not other items yet). THe generation will happen a bit later and slower." So the Meshy list also collects
  mobs drawn badly or with a poor model, and important armour and weapons; nothing is generated yet.
  **Huts beside a room: built 2026-10-05 on branch y13-hut-frontage, unseen.** A `hut` prop kind (data/props/rules.json,
  Open questions: the look of the stand-ins; barns, stables and houses seen beside a room (about 40 readings) as
  frontage too?; several huts seen (a village's, a hold's) draw one hut: more?
  **The user, 2026-10-05:** "If possible": barns, stables and houses seen beside a room (about 40) become frontage too,
  by the same rules (side named by the words, culture by region, none in elven places); where the words see several
  huts (a village's, a hold's), draw as many as fit the side. The hovel's door: keep +Z as the town frontage (check at
  the first look). Approved, not started.
  **Built 2026-10-10 (wire what's read, package 5, branch readings-p5-built), unseen.** Kinds `barn`, `stable`, `house`
  Open questions: the look (the cubby and woodshed's facing at this use, the cottages' size beside a room); the
  layer's other drift since its last regeneration (6 statues, a table, 2 campfires, a candle stand) was left out: a
  full regeneration takes it in.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
