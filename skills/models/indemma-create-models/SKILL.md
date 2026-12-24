---
name: indemma-create-models
disable-model-invocation: true
description: >-
  Make a new 3D model for Indemma from the wish to a kept, reviewed file (request row, reuse check, picture batch,
  Meshy image-to-3D, base-plate and leftover fixes, off-screen review, keep). Use after skill indemma-request-model found no
  model to reuse, when asked to "make/generate/order a model", write a Meshy prompt, run meshy.py, or judge a generated
  model (picture batches: skill indemma-picture-batches). Not for installing or placing one (import-meshy-kit, place-assets).
---

# Create models

Runs: this session (the user takes part); a fresh Sonnet worker only for bulk mechanical steps ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Request row: the wish is its row in docs/model-requests.md (indemma-request-model); set it `modelled` after the review says good, `rejected` with the reason otherwise.

Process and statuses: docs/current/model-process.md; tools and flags: docs/current/assets-and-models.md, "Making models".

1. Work in a worktree branch (AGENTS.md "Integrate"). Sessions only code and push; the coordinator lands and runs every bake (hand over as "PLEASE LAND branch @ SHA"). No bake and no `preview_bake.sh` for a model; judge models off screen as below. A model maker's worktree is a library checkout: run `tools/store.sh pull --local --library` first, so every library file is there (ADR 0196); a new model the game uses goes into the release set too (`tools/asset_census.py check --add-missing`).
2. **Reuse first, then the request row**: skill indemma-request-model step 1 (`tools/assets.py find WORDS --sheet=OUT.jpg` on the test machine and a look at the sheet, then `tools/assets.py request THING --for=PLACE --ticket=TICKET`, which refuses a second row). A piece that exists is placed (indemma-place-assets), not remade; on 2026-11-28 this cut eight wished models to four. A piece that fits only after rescaling counts as new; a retexture-only fit needs the user's yes (ADR 0111).
3. A wish anywhere else (a ticket, a handover) links to that row; no second list.
4. Read the rooms' words (both rooms for a way in) and the exits; draw a door only where the map has one.
5. Write the picture batch in indemma-knowledge (`tools/store_paths.py knowledge`), `generations/image-batches/<date>-<name>.md`: one numbered block per piece, the house preamble and style of the last batch, the rooms' own words quoted. The look is close to reality, muted and worn, with the player models as the yardstick (ADR 0454), never low-poly or faceted (`tools/meshy/family.json` looks, `python3 tools/meshy/prompt.py THING.json` prints a prompt). The user's paste copy and reference pictures go where skill indemma-where-files-go says for `docs/image-batches/`; render it with the local Codex CLI as skill indemma-picture-batches step 5 says (the ChatGPT app only as a fallback).
6. A special place built from parts: a Fable adviser reviews the pictures against the room words BEFORE any spend (model-process.md "Big places"; it caught thin chains and a kerbed ditch Meshy would have melted). One part (the entrance) first.
7. No picture yet and only a few needed: any session may draw them with `tools/tripo/tripo.py image` (docs/current/assets-and-models.md, "Pictures from Tripo"). Other pictures come in with `tools/images/img.py import FILE ID --provider codex` (a FILE.txt beside it is the prompt).
8. **Price first, spend only on the user's word** (a batch-level yes covers that batch at the stated price). Never call Meshy while the user is away; the budget is the user's word. `meshy.py ... --dry` prints a request without sending. Report credits spent and the balance (`meshy.py balance`) with each batch.
9. Generate: `meshy.py` reads the key from `~/.config/indemma/meshy.env` (never print the key), then `tools/meshy/meshy.py image3d JOB --image FILE --model meshy-t2.5 --texture-model meshy-n1 --polys N` (meshy-t2.5 is the house model, smart topology): 3000 module or prop, 6000 building, 12000 compound (soft cap a quarter over; more means generate again). `meshy.py image` is text-to-image only (about 3 credits). Never decimate or remesh.
10. Allowed fixes only: `tools/blender/drop_plate.py` (base slab; anything lying on the slab goes with it, e.g. a drawbridge deck: look after; add `--plane` only after looking), `tools/blender/cut_box.py` (cut leftover parts, e.g. a melted gate under a new part), `meshy.py retexture JOB --mesh FILE --image-id KIT_PICTURE` (`--model` defaults to meshy-n1; about 10 credits; to match a kit use the KIT's own picture, imported into the library first with `tools/images/img.py import`). Run Blender (skill indemma-blender sets `$BLENDER` from machine.conf) as `"$BLENDER" -b --factory-startup -P tools/blender/<tool>.py -- --input IN --output OUT`; never overwrite the input.
11. Review off screen: `tools/blender/render_views.py` (`--views front,quarter,back,top`), judged against the picture and the room words; compare the stone tone with the kit it stands beside (pictures come out warmer than the kits: repaint with retexture, about 10 credits, rather than generate again); a verdict per model (good, or rejected with the reason). Captures only as `tools/machine.sh --show` CAPTURES allows (`ask`: only when requested); never on the user's screen.
12. Copy each paid job to `"$(tools/store_paths.py keep)"/meshy/<job>`; rejects go in `rejected/`. Never delete anything in `keep/`.
13. Name each installed file after the place, room or kit slot it was made for (as the request row says), never after a loose look; a creature after its mob (indemma-tripo-bodies step 4). Record what the model shows, its search names, its job and the verdict, rejects too (`tools/things.py shown FILE.jsonl`, ADR 0540), and set the request row's status; then indemma-import-meshy-kit / `tools/assets.py install` and place-assets. No machine paths in committed files (AGENTS.md principle 7).

Lessons (the Blue Mountains, 2026-11-30):
- Meshy guesses depth from the picture: a flat front view makes a flat model. Ask for a high three-quarter view and say
  "as deep as it is wide" for round things (the stone tree). More triangles do not fix it.
- Thin parts melt (threads, spokes, chains): ask for chunky solid parts (the loom and wheel were redrawn).
- Run Meshy from the branch's own worktree: it writes the jobs into data/images/library.json there.
