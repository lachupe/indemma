---
id: "A.13"
kind: "feature"
status: "superseded"
priority: "P2"
area: "assets"
legacy_id: "A.13"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6362-6392"
closed: "2026-10-29"
---

# A.13 One size table for models

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6362–6392

- **A.13 One size table for models** (F H · U H · I H · C S) *the user, 2026-10-06: "double check the sizes, this is
  important"*. `docs/model-sizes.md` holds the sizes measured from the code and the installed GLBs, plus every wrong
  number in the docs. The key numbers: 1 unit is 1 m; dwarven walls 1.0 deep (drawn 0.5 a face); the dwarven doorway
  opening 1.44×2.75; a dwarf 1.25 tall. A bug came out of it: there is one shared door-leaf file, scaled from
  3.0×3.6×0.8, so a leaf modelled at its true 1.44×2.75 would be drawn 0.66×2.06. Open questions (the doc's "Open",
  each with a recommendation):
  - Door leaves, decided 2026-10-06. The user: "I would hope we would model proper sizes in the future and remove the
    workarounds. For now, there apparently needs to be a workaround with the sizes." So:
    - The goal is every model made at its true drawn size, with no scale-to-fit.
    - Prompts and the size table always give the true size (dwarven leaf 1.38×2.69×0.25; elven a pair of 0.82×3.6×0.12).
    - For now, a native leaf size per kit in `WallKitRule.KITS` (file, W/H/D, single or pair), so true-size leaves draw
      right. The shared 3.0×3.6×0.8 stretch goes once every kit has its own leaf.
  - Dwarf-scale furniture, decided 2026-10-06 (the user took the recommendation): `dwarven` appearances in
    `rules.json` for table, chair, bench, chest and bed at about 0.74× (table about 0.62 high), low and broad, modelled
    at that true size. Hobbits later, the same way, at about 0.65×.
  - Heights, decided 2026-10-06: a dwarf is 1.25 (the client's value; fix the prompts' 1.35), and a troll is 2.6 as a
    mob and as a player alike (the client's player table says 2.3 and changes).
  - Decided 2026-10-06 (the user took all three recommendations):
    - New dwarven and elven wall panels are 1.0 deep raw, house walls 0.6.
    - A grand dwarven portal is its own kit piece with its own measured opening; the kit doorway stays 1.44×2.75.
    - Hobbit-scale furniture waits until Shire interiors get their own pieces.
**Landed 2026-10-06 (466b0c7f; history in docs/history/todo-done-2026-10.md):** per-kit `own_leaf: {file, size, pair}` in `WallKitRule.KITS`; table and anvil native heights; dwarf-size furniture by resizing (table 0.62, chair 0.70, bench 0.66, chest 0.55, bed x0.735).
  - **Left:**
    - The leaf models themselves, made with Tripo P1: dwarven single 1.38×2.69×0.25; elven a pair of 0.82×3.6×0.12.
      Then add `own_leaf` to each kit and drop the shared-leaf stretch (it is marked TODO A.13).
    - The elven switch to gate-open plus its pair, after the user's look at the Tripo work and tripo-trial's landing.
    - Proper low and broad dwarven furniture models; the user holds these.
    - The player troll at 2.6.
    - No dwarven open archway is wanted as a model: `dwarven/gate` is one, open and carved on both faces (looked at
      2026-10-08; docs/meshy-generation-list.md 15). The open question is when its leaf hangs (U).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
