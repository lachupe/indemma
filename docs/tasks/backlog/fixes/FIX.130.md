---
id: "FIX.130"
kind: "fix"
status: "done"
priority: "P2"
area: "assets"
legacy_id: "FIX.130"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6046-6047"
closed: "2026-10-25"
---

# FIX.130 rooster_death_smoke red on main

## Current triage

Reproduced on main (18a8f4b3): the rooster resolved to `res://assets/creatures/tripo/Swan_Tripo.glb`, so the
checks that pin the fowl silhouette and the FIX.28 fallback failed, and a dead rooster was not `_dead` until its
1.67 s Death clip had finished.

The cause is the pool, not the clips: the fowl pool (words duck, goose, hen, chicken, swan, `exclude: meshy`)
held only the two Tripo waterfowl, and "rooster" names neither, so the hash pick served it the swan. Both Tripo
birds do have keyed Death clips (checked in the files and in-engine: the clip ends with the body lying on its
side), and neither has a clip to lie down by, so MUME's "incapacitated"/"mortally wounded" already fell to the
shared fallback — but with clips of its own the rooster never reached it for its death, and the TODO's reading
that the swan has no death clip at all does not hold. The waterfowl now have their own entry, so the fowl pool —
the farmyard birds and the waders, which have no model of their own — falls back to the fowl silhouette again
and the rooster dies by the shared fallback (BodyFade.settle()/topple(), FIX.28).

Evidence: ["TODO.md:6046 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6046–6047

- **FIX.130 rooster_death_smoke red on main**: the fowl pool holds the Tripo swan (Swan_Tripo.glb), which has no clip to
  die or lie down by. Owner: none yet.

## Handoff / resume

Updated: 2026-10-13 Europe/Berlin
Branch: opencode/fix-130
Commit: on this branch
Implemented: `data/creature_catalogue.json` — the waterfowl (duck, ducks, mallard, goose, geese, swan, swans)
take their own entry with the two Tripo bodies (`models: [duck, swan]`, `exclude: meshy`); the fowl entry keeps
only the farmyard birds and the waders with the model words that would serve them (goose, hen, chicken), so its
pool is empty again and every fowl without a model of its own is drawn as the fowl silhouette. The swan model
itself is untouched and "a swan"/"a mallard"/"a duck" still draw the Tripo bodies. No test or code changed.
Validation: `./run.sh --headless --script tests/rooster_death_smoke.gd` OK (12 checks, was 4 failing), and
`creatures_smoke` (2755 checks) and `room_mobs_smoke` (154 checks) still green; `tools/quick_gate.sh
rooster_death_smoke` PASSED. Nothing was rendered or seen in a room.
Next action: land the branch; then the rendered check — a rooster lying incapacitated and dead in the
Cockfighting Grounds (does the topple read as a fall, does the corpse linger and fade), and the silhouette
among a room's other figures.
Blockers / unverified: nothing seen rendered or live. `data/mobs/zone_models.json`'s seed (generated 2026-10-10)
still files the generic fowl under the swan for the zones they stand in; it is a seed for model preloading,
regenerate it with `tools/zone_models.gd` when the map is next refreshed. Left alone deliberately: a body that
has a death clip and is already lying stands up to fall by its clip, and `_dead` waits for the clip to end
(1.67 s for the Tripo birds) — the existing FIX.28 fallback only ever covered bodies with no clip at all.
Proposed TODO / changelog text: FIX.130: the waterfowl have their own catalogue entry, so the fowl pool no
longer draws every farmyard bird and wader as the Tripo swan; a rooster is the fowl silhouette again and dies
by the shared fallback (FIX.28).

## Decisions and evidence

- Closed 2026-10-25 by test: rooster_death_smoke (a rooster draws as the fowl silhouette, falls over and is dead by the shared fallback, a body with a death clip is not rolled, death order in a room), fast tier passed on 9bbb62649.
