---
id: "FIX.20"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.20"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2528-2540"
closed: "2026-12-12"
---

# FIX.20 / boundaries: the user's look at the bands

## Current triage

Natural bands implemented; prop inset, long partial-side run and visual density remain.

Evidence: ["TODO.md:2528 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2528–2540

- **FIX.20 / boundaries: the user's look at the bands** (F M · U M · I S · C S). A closed rock or hedge side is a
  band across the edge since 2026-09-30 (CHANGELOG "Closed sides are bands across the edge", "Bands, second pass",
  "Bands on the Hermite ground"; `MapRoomView.build_band()`; `terrain_smoke` "bands", `variance_smoke`). Captures,
  off screen, in `/home/aza/mume/handover-files/todo-handover-session/followups/`: `boundaries/` (before and after),
  `boundaries-2/fplus/` (the second pass, in Forward+) and `bands-hermite/`. Left:
  - the user's look at those, and at how dense the trees, undergrowth and boulders stand on a hillside *user*;
  - props on a closed natural side still stand at `MapProps.ROUGH_INSET` (1.5), inside the band (`band_depths` is
    there for a prop pass; changing the insets moved props and broke `props_smoke`'s fixtures);
  - long sides' pieces shorter or smaller than a cell keep the old run;
  - on faces steeper than about 1.2 little stands but at rim and foot;
  - band trees are hidden, not faded, while their side fades;
  - the Intel GPU.

## Decision 2026-12-11: closed

The user, 2026-12-11 (trackc-decide-1211): close, together with FIX.701 / FIX.20 (one question for the pair). The look it waited for is taken in playtest; anything wrong there becomes a new ticket with its own pictures.
