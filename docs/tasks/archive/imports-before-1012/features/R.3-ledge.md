---
id: "R.3-ledge"
kind: "feature"
status: "done"
priority: "P1"
area: "performance"
legacy_id: "R.3-ledge"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5018-5033"
---

# R.3 Outdoor ups and downs drawn as a ledge, not stacked

## Current triage

Distinct R.3 outdoors/ledge request; newer direction-first facing ways and vertical geometry work implements substantial parts. Verify current residuals rather than confuse it with ground unification R.3.

Evidence: ["Archived TODO line5018; Oct10–11 vertical/facing-ways changelog"]

The legacy ID `R.3` was reused for different requests. This record has a distinct stable suffix.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5018–5033

- **R.3 Outdoor ups and downs drawn as a ledge, not stacked** (F H · U H · I H · C M) *user idea, 2026-10-01*: in NOC
  and other high mountain areas a path often goes A - B, B up to C, C - D, and MMapper (and the grid) put C right
  above B. Two outdoor rooms stacked one over the other make no sense to the eye. Draw them instead as two smaller
  rooms offset along the way's direction, joined by a long climbing stair or ledge:

          C ---- D
         /
        /
  A -- B

  Where: up/down exits between two outdoor rooms (not caves, not buildings), steep by the elevation or the
  height facts; the offset and the ledge's length from the slope; the walker climbs the ledge. Goes with the
  Pandora package (P3/P4, `docs/terrain-pandora-plan.md`) and R.2's ground; the rule is a per-area option in
  `data/world/pandora_areas.json` and a general rule for outdoor vertical exits elsewhere.
  - State 2026-10-02: rounds 1-5 on main, inert until a shipped layer marks a climb; they ship with the mountain block (misty-block), which now waits for the land-as-cliff route the user chose ("no straight lines in the nature"; perf with the Opus adviser, Architecture's shader and mask files to be agreed).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
