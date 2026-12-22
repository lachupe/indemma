---
id: "FIX.66"
kind: "fix"
status: "done"
priority: "P3"
area: "bugfix"
legacy_id: "FIX.66"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2014-2022"
closed: "2026-10-12"
---

# FIX.66 A gap and a stray wall beside The King's Road by the Palisade where there is no exit

## Current triage

Fornost hand gap fixed by the 2.1b redo; zero partly covered cells in Fornost, Bree and Havens. General drawing issue remains separately in FIX.66b.

Evidence: ["TODO.md:2014", "git d5fc76b5"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2014–2022

- **FIX.66 A gap and a stray wall beside The King's Road by the Palisade where there is no exit** (F H · U H · I M · C S)
  *the user, same screenshot*: to the right (east) of the road the paving stops short, and a piece of wall stands by
  itself after an empty strip, though no exit leads that way. Probably from 2.1b's stretched and half-cell rooms
  (Arassuil's Way over 215,-5..-1, half-cell neighbours) leaving part of a cell unclaimed. Fix with the 2.1b redo
  (sections moved together, rooms using their whole cells, the user's rule); check headless that no strip of a cell
  in a town is left unclaimed between rooms.
  **Both ways** *the user, 2026-10-04*: the Fornost cases are general; fix the rule or drawing code that produces them
  and also move the actual rooms as hand data where that applies.
Hand data done 2026-10-04 with the 2.1b redo (d5fc76b5): the cell east of the King's Road by the Palisade is the Overgrown Garden and the Arcade of Shops; tools/town_strips.gd counts 0 partly covered cells (Fornost, Bree, Grey Havens); history in docs/history/todo-done-2026-10.md
