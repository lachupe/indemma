---
id: "FEAT.651"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"judgement": "The user chooses to shrink or retire Fornost_Tile.glb", "scenario": "The release set's video total falls by the file's size or the file is a normal size"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "tools/asset_list.py and the release set check before and after"
deep_check: "None: no room places the file"
landed: "a02c4899dff3 2026-12-17"
user_word: {"quote": "its gone, close", "day": "2026-12-17", "source": "status page answer a07837f96a1f, 2026-12-17 22:07 UTC, to the question about FEAT.651", "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FEAT.651 — Fornost_Tile.glb takes 235 MB of video memory and is placed nowhere: retired, with the Rivendell valley model
## Goal and scope

Request: the user, 2026-12-16: "Slow loading of the walls is still an immense issue. And sometimes models." and "Kits, walls, some of the most used models should be preloaded always. Before we release the game as "ready to be played"." The proposal naming this ticket was accepted: "Sounds good, file tickets (see new methods), start first tickets". All four quotes: [the plan](../../../plan/loading-track.md).
Outcome: `props/meshy-icons/Fornost_Tile.glb` costs 235 MB of video memory alone (the largest single file in the
study) and no room places it. Either shrink it to a normal model size (indemma-fix-models) or retire it
(indemma-manage-assets). Which one is the user's choice.
Depends on: none.
Constraints: ADR 0404 (the models cache), the asset catalogues.

Fact and owner: the release set and catalogues (indemma-manage-assets).

## Acceptance

- The release set's video total falls by the file's size, or the file is a normal size (a few MB), with its use recorded.
- No room loses a model.

## Validation

- Fast: `tools/asset_list.py` before and after; `test_release_closure.py`.
- Deep: none needed; no room places the file.

## Answer 2026-12-17

The question: - Fornost_Tile.glb is a big model placed in no room. Shrink it to a normal size and keep it for later use (recommended),
  or retire it?

The user's words (status board answer a07837f96a1f, 2026-12-17 23:07):

> its gone, close

The judgement is answered: retired (landed in a02c4899df). The record stays needs-verification until the builder is attributed and a fresh reviewer checks the criteria (verification routes, ADR 0370); then it closes.

## Decisions and evidence

- Study section 1: 235 MB video, 0 placements. Asked nothing yet, by the proposal's word: the choice is the user's.

## Handoff / resume

Updated: 2026-12-16 (CET)
Commit: branch fix/fornost-tile-shrink-1216
Implemented: both files retired, not shrunk. The user, 2026-12-16: "Oh, replace it, asap." Then: "codex is out, render the image using meshy" (three candidate pictures made, 9 Meshy credits, none used; the decimated copy of 39,956 triangles and 4.8 MB, 2048 px texture, stays in scratch storage only). Then: "Oh, do we even use the model?? Because we replaced it with something self built" (Fornost is drawn from fornost_citadel and the other self-built pieces; the Hi3D tile was "rejected for use" on 2026-11-22). Then: "There is another one, of rivendell, get rid of both of them, if they are even loaded" (town/hi3d/Rivendell_Valley.glb with its two textures, 66 MB in the store, retired as Rivendell's look on 2026-11-29 and in no release set).
Outcome: props/meshy-icons/Fornost_Tile.glb (298,239 triangles, 894,660 vertices, 33.7 MB, 4096 px texture, about 235 MB of video memory) and its Image_0.jpg left the release set (data/release/props.txt), the library packs props and town (store push --prune; Rivendell's three files and sidecars too) and the catalogue rows (icons_fornost_tile in imported_pieces.json, the stand-in row, the doors row, the provenance row). The loading branch's preload list includes every stand-in row, so this also takes the tile out of the preload. The originals stay in keep/meshy/fornost-tile-full and keep/hi3d/rivendell-valley/installed-town-hi3d. Both thing records are not-needed with the history kept and a retired note; layout_hand.json's Rivendell evidence is untouched.
Validation: asset census, tools/things.py check (no new problem), store check, the one gate.
Next action: the coordinator lands it. NEEDS BAKE: see the hand-over.
Blockers / unverified: no capture Godot run; video memory 235 MB is the study's figure, not re-measured.

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-16. Judged SHA: a02c4899df. That is the landed commit. Verdict: LAND. Original: <storage>/reviews/feat651-review.md.

## Closed by the user, 2026-12-17

> its gone, close

Source: status page answer a07837f96a1f, 2026-12-17 22:07 UTC, to the question about FEAT.651. Recorded by de1f7735-7aa1-43a8-b8e6-bbcdf0609d17.
