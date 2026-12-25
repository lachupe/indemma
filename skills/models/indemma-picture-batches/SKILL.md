---
name: indemma-picture-batches
disable-model-invocation: true
description: >-
  Make, render, check and take in a picture batch for Indemma models (rendered with the local Codex CLI, no credits, or
  a few pictures at once with Tripo's API). Use for "write a picture batch", "render the pictures with Codex", "render a picture with Tripo", "batch for ChatGPT", "export prompts", "check the pictures",
  "import the inbox", "review/verdict a batch", a model write-up or brief for mobs and items, or before any picture
  goes to Meshy or Tripo.
---

# Picture batches

Runs: this session (the user takes part); a fresh Sonnet worker only for bulk mechanical steps ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Request row: each block names its request row in docs/model-requests.md (indemma-request-model adds one first when none does); when its picture is in the inbox and checked, set the row `picture` and link its prompt.

How-to: docs/current/assets-and-models.md, "The picture library"; the frames and checks: docs/references/tripo-pictures-2026-10-27.md; the process: docs/current/model-process.md steps 2-3.

1. Work in a worktree branch; batch files and prompts are knowledge (indemma-knowledge, `tools/store_paths.py knowledge`), what the game reads stays in Indemma.
2. Look rule (the user, 2026-11-19 and 2026-12-21, ADR 0454): close to reality, muted and worn, natural proportions and materials; not a photograph, not cartoonish, not high fantasy; never low-poly, faceted, Kenney or Quaternius. Light versions may be "very light low-poly" (2026-11-21). Never copy a batch marked "SUPERSEDED preamble"; copy the preamble of the last good batch and the class look of `tools/meshy/family.json`. `tools/look_rule.py` refuses a prompt that breaks it: `meshy.py`, `tripo.py` and `bulk_images.py` call it.
3. Briefs first, when a mob or item has none: `tools/model_writeup.py prepare --kind=mobs|items --run=DIR`, then `tools/claude_batch.py` (Batch API, ask before spending), then `model_writeup.py store` (it refuses unknown keys, unquoted words, prompts over 600 characters; resend `DIR/again.txt`).
4. Write the batch, one of two ways:
   - a place, building or prop: by hand, `generations/image-batches/<date>-<name>.md` in indemma-knowledge, one numbered block per piece, the rooms' own words quoted (both rooms for a way in; a door only where the map has one). `python3 tools/meshy/prompt.py THING.json` prints a prompt. A special place from parts: Fable reviews the pictures against the room words before any spend.
   - briefed mobs and items: `tools/images/bulk_images.py export [--family mob|item] [--route meshy,tripo] [--ids ...] --name N`; a body for Tripo: `export --frame model --ids mob:... [--views front,left,back]` (`tools/images/model_frames.py`: neutral stance by body kind, T-pose biped, plain background, even light).
5. Render it with the local Codex CLI (the user, 2026-12-10: "point everyone towards codex local tool"): one `NAME.txt` prompt per piece in the batch's inbox folder, then in that folder `codex exec --skip-git-repo-check -s workspace-write "For each NAME.txt in this directory: generate one image with your image generation tool from its exact text and save it as NAME.png. Do nothing else."` (a few pictures a call; a long call goes to the background). The ChatGPT desktop app is the fallback only when Codex is not available. The inbox: skill indemma-where-files-go, "Picture batches".
   A few pictures, or Codex is at its limit: `tools/tripo/tripo.py image JOB --prompt "..." --image-id ID` (GPT Image 2.5, 5 or 10 credits, filed at once, so step 6 falls away) and `tripo.py views JOB --from-id ID` for the four sides; budget and the way from another machine: docs/current/assets-and-models.md, "Pictures from Tripo".
6. Take them in: `bulk_images.py import NAME [--by name|order] [--dry]` (files each under `things/<family>/<slug>`; saved files move to `done/`, never deleted), or one by one `tools/images/img.py import FILE ID --provider codex` (a FILE.txt beside it is its prompt).
7. Check each picture. Automatic: `python3 tools/images/model_frames.py check FILE KIND` (import runs it: refused when it touches an edge, on a busy background, a biped's span under 0.92 of its height (not enough for a body: player and humanoid bodies follow indemma-body-pictures, with build bands and a hand check); noted when small, several figures, views of different scale). By eye: `bulk_images.py review NAME` writes `review.md` (number of legs, proportions, the right creature, hands, clean sheet), then `bulk_images.py verdict NAME N ok|redraw WHY`. Only an `ok` picture goes on to a 3D model.
8. A player or humanoid body for Tripo multi-view is not a batch block: indemma-body-pictures (OpenAI API, A-pose, five open fingers, measured proportions).
9. `bulk_images.py status [NAME]`; `img.py index` rewrites `data/images/library.json`. Then indemma-create-models (Meshy) or indemma-tripo-bodies (Tripo Studio).
