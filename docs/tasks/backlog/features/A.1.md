---
id: "A.1"
kind: "feature"
status: "superseded"
priority: "P2"
area: "assets"
legacy_id: "A.1"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6393-6427"
closed: "2026-10-29"
---

# A.1 Packs to fetch by hand or buy

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6393–6427

- **A.1 Packs to fetch by hand or buy** *user*. On 2026-09-29 the Standout 7 Wizard, Elf, Army,
  Skeleton, Golem and Horror tiers, the Universal Base Characters and Outfits (as raw stock in
  `assets/creatures_stock/`), the Treant pack, the Low World kit (gitignored,
  `tools/install-lowworld.sh`), the Easy Enemy Frog and Wasp and the Farm Sheep were installed
  (`docs/packs-wanted.md` has what is still missing); the Base tier and the Bestiary Source were
  not. The tables below are the list as it stood. Put each in its folder,
  as `assets/creatures/README.md` describes. Free Standout 7 LOWPO tiers from itch.io (licences
  unrecorded):

  | Pack | For | Folder |
  | --- | --- | --- |
  | Wizard | Gandalf, Saruman, Radagast, guild mages | `standout7/wizard/` |
  | Elf | Elrond, Glorfindel, the elves; perhaps a female elf | `standout7/elf/` |
  | Army | Gondor, Rohan and town guards | `standout7/army/` |
  | Skeleton Army | barrow undead | `standout7/skeleton/` |
  | Golem | constructs; renamed into `standout7/troll/` it replaces the troll stand-in, and a lava recolour is a free stopgap Balrog | `standout7/golem/` |
  | Horror | wraiths, undead, the werewolf | `standout7/horror/` |
  | Base | a generic NPC body | none named |

  Other packs:

  | Pack | Terms | For | Folder |
  | --- | --- | --- | --- |
  | Quaternius Universal Base Characters + Modular Character Outfits – Fantasy | CC0 | put each outfit on a body and save it first, e.g. `Ranger_Man.glb` | `quaternius/universal/` |
  | Tennessippi Free Treant Pack | free | ents, huorns, willows | `treant/` |
  | Low World – Forest Animals Kit | US$9.99 | bear, boar, deer, fox, moose, rabbit, stag and wolf, with the only animal sleep clips found | `lowworld/` |
  | Quaternius Bestiary Source | Patreon, QAL v1.0 | demon knight (Balrog), armoured brute (troll, giant), werewolf (warg) | `quaternius/bestiary/` |

  Buying the Bestiary, and putting QAL files in a public repository, are the user's call.

  Optional:
  - the Drive glTFs of the Modular Farmer, both Adventurers and the Witch. They would replace the
    poly.pizza copies and settle the Witch's label; `races.json` would change .glb to .gltf.
  - Easy Enemy Frog and Wasp (CC0, Drive), for frogs and lizards;
  - the Farm pack's Sheep (CC0).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
