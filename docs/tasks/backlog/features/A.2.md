---
id: "A.2"
kind: "feature"
status: "superseded"
priority: "P2"
area: "assets"
legacy_id: "A.2"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6428-6457"
closed: "2026-10-29"
---

# A.2 Creatures on stand-ins or silhouettes

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6428–6457

- **A.2 Creatures on stand-ins or silhouettes** (`data/creature_catalogue.json`):

  | Creature | Stand-in today |
  | --- | --- |
  | Troll (also the troll player race, and Bert, Tom, Bill and Crusher) | none since 2026-09-29: the Standout 7 Rock golem as Stone_Troll |
  | Giant | the Thug at 3.2 |
  | Bear, including Beorn's | the Low World bear where installed (gitignored), else the wolf |
  | Boar | the Low World boar where installed, else a pig with only Idle and Jump |
  | Warg | the wolf (the Low World one too where installed) |
  | Wraith | none since 2026-09-29: the Horror Ghost, darkened |
  | Balrog | Ash_Walker at 3.5, with embers |
  | Treebeard and the Ents | a bark-tinted Monk |
  | Old Man Willow and huorns | a tree silhouette until 2026-09-29; the plant archetype (willows, huorns, ents) draws the treants now |
  | Hobbit (a stout, barefoot hobbit is wanted) | townsfolk at 1.10 |
  | Wose, crow, songbird, mouse, big cats | other stand-ins |
  | Arwen, Galadriel and Goldberry | the male Elf_Archer, although women's bodies now exist |
  | Uruks | generic orcs |

  - Since the packs of 2026-09-29 (merge db891f3, `docs/model-coverage.md` has the counts): the
    troll, wraith, ents, wizards, elves, soldiers, skeletons, golems, bear, boar, frog, wasp and
    sheep have models; badgers and wolverines are drawn as the Low World rabbit; the Vampire and
    the moose are only choosable by hand; Cethiel's dragon (converted, four clips) rests 0.30
    below the origin and needs grounding before it is vendored; the Forest Monster (converted,
    six clips, textured) is not vendored yet, for troll or huorn once its look is judged; both
    in `../assets/downloads/fetched-2026-09-29/blender-proof/`.
  - Update the notables' `stand_in` notes; a female elf body is still wanted.
  - There is no dwarf woman and no orc woman.
  - 15 kinds are plain silhouettes: snake, bat, fish, insect, crawler, plant, undergrowth, fowl,
    sheep and goat, lizard and frog, dragon (including Mithnaur), demon, construct, kraken-like
    beasts, mist.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
