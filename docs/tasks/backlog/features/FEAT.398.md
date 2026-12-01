---
id: "FEAT.398"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed 2026-11-28; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.398 — A generated asset list after each release replaces model-usage.md (ADR 0161)
## Goal and scope

ADR 0161: the hand-kept "built, not used" list (`docs/model-usage.md`, last counted 2026-11-07) is replaced by an asset list the
landing generates after each release bake, never edited by hand. For every installed piece (`data/props/imported_pieces.json`):
what it is, its pack or batch, what places it (rule kind, pick list, hand row) and the rooms drawn. The counting exists:
`tools/model_usage.gd` (Godot, about 25 minutes, a Light job) and `tools/model_usage_merge.py`; `tools/asset_names.py` resolves
the names (report only).

1. Run the count as a step after the release verify (or from the bake's own outputs if they hold which piece each room draws,
   which would avoid the 25-minute Godot run: check first).
2. Write the list to the store or `storage/` (generated, not committed), and print the change since the last release in the
   landing summary: newly installed and never drawn, stopped being drawn.
3. Delete `docs/model-usage.md` and the integrator's refresh note; point model-requests.md, model-process.md and the
   manage-assets skill at the generated list.

## Acceptance

- After a release, the list exists for that release without anyone running a tool by hand.
- The landing summary names the change since the previous release; exit status never depends on it (ADR 0152).
- No hand-kept "not used" list remains.

## Validation

Unit test of the summary diff on two fixture lists; `tools/quick_gate.sh`; one package where the list appears.

## Decisions and evidence

- The user, 2026-11-28: "The unused models list might ok to replace, we should have an asset list somewhere else, automated,
  anyways" (ADR 0161). No credits recorded per model ("No").

## Step 1: what the bake's outputs say (2026-11-28)

They say enough to build the list in Python; the 25-minute `tools/model_usage.gd` run is not needed for it.

- `data/overlays/props.json.gz` (the props layer): every room's prop kinds and looks, through `data/props/rules.json` each kind's
  `pieces`, `any` lists and `appearances`. A kind's lone piece is certain; one of an `any` list, or a culture's or facet's appearance,
  is chosen by the game (PropLooks.any_piece(): a hash of room, slot and index, the room's banned styles, culture and item state),
  which no output records: those rooms are `may`.
- `side_pieces.bin`: every side piece by edge (rooms from the edge key); a kit piece carries its file (certain), the others a mesh
  name the client turns into a model by SideDraw.MODEL_OF (read from the source; several models = `may`).
- `edges.json.gz`: `models` (house and room models over rooms), each portal's `model` (the entrance look the bake chose), the kit
  doorways' files (wall kits, kept as files: no piece).
- `surface.json` `sockets`: each gem's piece and parts on its rooms (laid and drawn). `mouth_seats.json` `frames`: cave mouth frame
  models and leaves. `gems_hand.json`, `found_land.json`, `sites.json`: nothing beyond these.
- Missed by every output: NatureKit scenery grown from the land (trees, cover plants), stairs (ways.json), murals by culture, the
  town kit and wall kits inside rooms, and any model a system's code picks at run time. Those pieces get the files that name them
  (tools/model_census.py's scan) and status `named`.

## Handoff / resume

Updated: 2026-11-28
Commit: branch feat/398-asset-list
Implemented: `tools/asset_list.py` (build, unused, piece, room, diff), run by `tools/land.sh` after a landing whose release bake ran
(into `<storage>/asset-list/asset-list-<sha>.json.gz` and `latest.json.gz`, the change since the last list printed; never fails the
landing); `docs/model-usage.md` deleted; model-requests.md, model-process.md, assets-and-models.md, room-kinds.md and the
manage-assets and request-model skills point at the list. Unit tests: tests/test_asset_list.py (fixtures).
Validation: unit tests; a trial build on main's data/world (899 pieces: drawn 143, may 362, named 152, built not used 242); quick gate.
Next action: one package whose release bake writes the list (acceptance); then the coordinator raises pieces unused 14 days.
Blockers / unverified: the list's appearance in a real landing summary (needs a package).
