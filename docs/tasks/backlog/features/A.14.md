---
id: "A.14"
kind: "feature"
status: "superseded"
priority: "P2"
area: "assets"
legacy_id: "A.14"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6146-6167"
closed: "2026-10-29"
---

# A.14 Proper player character models, several per race, class and sex

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6146–6167

- **A.14 Proper player character models, several per race, class and sex** (F H · U H · I H · C XL) *the user,
  2026-10-06*: "we need proper, really proper character models. More then one per class, race, sex. A few variants."
  First of the model work. The list is `archive: models/player-character-models.md (git tag docs-archive-2026-10-21)`: MUME's nine playable races from the help
  files (subraces left out for now, except the Beornings), the classes that make sense for each (Warrior, Ranger, Scout,
  Healer, Mage, and Shaman for the Shadow's casters), both sexes, three variants each: 30 race and class pairs, 62 cells,
  186 models. Trolls and Beornings are warriors only; the Beornings are a special case with two forms, man and bear
  (the user, 2026-10-06).
  Today a dwarf, orc or troll of either sex shares one or two men's bodies, hobbits are scaled townsfolk, and the bear
  has none (`data/races.json`). Every model is a rigged humanoid the Universal Animation Library drives (the bear a
  quadruped with its own clips), at its true height (A.13), with no weapon in its hands.
  - **First batch, generated before any other model** (the user, 2026-10-06): per race a warrior type, a caster type
    (where the race has casters) and a slender type, male and female; trolls get warrior and slender, Beornings the
    warrior in man shape and the bear. 50 models, one each, standing in for every class of their type until the rest
    land. Table in `archive: models/player-character-models.md (git tag docs-archive-2026-10-21)`, "The first batch"; prompts in `archive: models/player-character-prompts.md (git tag docs-archive-2026-10-21)`.
  - **Open questions:** three variants per cell everywhere? Is the Shadow's caster a
    sixth class, Shaman, in `races.json`? Whole models per variant, or one base body per race and sex with outfits?
  - **Done 2026-10-09** (f923a279): the first batch's warrior man and woman for each of the eight races (16), rigged,
    first in data/races.json.
  - **Done later the same day (player-classes, 3055533e):** the caster and scout man and woman of seven races, the
    Beorning man and woman, a slender troll man and woman (no troll scouts or casters, the user); the Beorning's bear
    form names Bear_Tripo.glb but is not drawn as a form yet. Open: the second and third variants per cell (A.14's
    three per cell).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
