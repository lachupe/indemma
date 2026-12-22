---
id: "BAKE.146"
kind: "bake"
status: "open"
priority: "P1"
area: "fix"
renamed_from: ["FIX.1202"]
owner: "unassigned"
verification: {}
---

# BAKE.146 — Bake outputs under data/world are committed to git; move them to the world pack
## Goal and scope

Request: the user, 2026-12-16, on learning that bake outputs under `data/world` are committed: "How did this happen,
actually? We aligned to push bake either to other repo or possibly even just on a branch of that other repo", then
"Write the ticket, it has to be fixed".
Outcome: no bake output is committed to the game repository. Every file a bake writes goes to the store's world pack
(or stays in the local piece store, ADR 0256), and a release commit on main carries only `data/store.json`, the pointer.
Inputs that sit under `data/world` today (hand layers, readings) move to an input folder, so `data/world` holds only bake
outputs and is ignored by git as a whole. Out of scope: the game's map seed (`data/map/`, ADR 0265) and the overlays.
Depends on: none.
Constraints: ADR 0256 (bake results live in the piece store; inputs stay text in git), ADR 0262/0310 (the world pack
holds the files the game reads), ADR 0198 (release assets go to the store's repositories). Be very careful with bake
changes (the user, 2026-12-16: the per-edit bake only just works): the bake's output set, reach and resume must not move.

Fact and owner: new: `world.output_kept` (where each bake output is kept); owner `bake/shared/manifest.py` OUTPUTS.

## Acceptance

- `git ls-files data/world` lists no file that `bake/shared/manifest.py` OUTPUTS names, and OUTPUTS has no `"git"` kind
  any more; a contract test forbids it (ratchet to 0).
- A release commit on main changes `data/store.json` (and the changelog) only; `manifest.release_files()` names no
  `data/world/` path.
- A fresh checkout plus `tools/store.sh pull` gets every world file the game and tests read, as it does today for the
  `.var`/`.bin` files.
- Inputs now under `data/world` (`*_hand.json`, `rule_settings.json`, `readings/`, `special_places_*.jsonl`, and any
  other file the bake only reads) live in an input folder; `bake/needs.py` and `bake/stale.py` read them from there.
- Files that are neither read nor written by any current step are retired, not moved (check each first: `exits.json`,
  `map_lineage.json`, `pandora_areas.json`, `relief.json`, `bake.json`, `discovery/`, `room_notes.json.gz`,
  `features.json.gz`).
- Git history keeps the old files; no rewrite of history.

## Validation

Fast: a contract test that OUTPUTS has no git-kept entry and that no tracked file under `data/world` is a bake output;
tests/test_bake_folders.py and the stale/needs tests on the moved inputs. Deep: one package bake on the coordinator's
next batch shows a release commit that touches only `data/store.json`, and a fresh worktree plus store pull runs the
game and quick_gate green.

## Decisions and evidence

Found 2026-12-16 (Board topics session, ops-split inventory `<storage>/ops-split-1216/big-files.txt`):
- The binary world pack (`.var`/`.bin`, about 90 names) already follows the agreement: `.gitignore` lines 47-122 keep it
  out of git and the release pushes it to the store's world branch.
- `bake/shared/manifest.py` OUTPUTS still marks 11 outputs as kept `"git"` ("committed beside it"): world.json,
  edges.json.gz, sites.json, play_zones.json, steps.json, mouth_seats.json, front_stairs.json, room_floors.json,
  people.json, massifs.json, manifest.json. `release_files()` commits them on every release, so every landing with a bake
  adds a commit like 2a084c4a07 "Release bake for the landing of ...". Since 2026-12-05: manifest.json 51 changes,
  world.json 29, edges.json.gz 16, sites.json and play_zones.json 15 each.
- So the agreement was applied to the binary twins (ADR 0262) and to intermediates (ADR 0256), but the JSON outputs kept
  their old `"git"` kind; no ADR decided to keep them in git. That is how it happened.
- 819 tracked files, 39 MB, under `data/world`: 556 are place readings (inputs), about 30 are top-level JSON (outputs
  and hand layers mixed). The repository pack is 1.48 GB.

## Handoff / resume

Updated: 2026-12-16
Commit: records/world-outputs-out-of-git-1216
Implemented: ticket only.
Validation: none yet.
Next action: classify every tracked file under `data/world` as output, input or dead (bake/shared/manifest.py OUTPUTS and
the step reads), then one branch: move inputs, switch git-kept outputs to the world pack, contract test.
Blockers / unverified: whether the game reads any git-kept output before the store pull on a fresh install (check
the release export and `tools/store.sh pull` order).
