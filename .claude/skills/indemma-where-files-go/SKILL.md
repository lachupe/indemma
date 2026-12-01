---
name: indemma-where-files-go
description: >-
  Decide where a Indemma file belongs: the repo (what the game, bake and tools read; tickets; Indemma's own docs),
  indemma-knowledge (game and lore studies, prompts, findings), the store (the library of packs, its release set and closed files), keep/ (paid or
  unremakeable sources), storage/ (scratch), or a session's scratchpad. Use before saving any output, a study, a run's
  results, a download, pictures or a big file, when asked "where do I put this", and before deleting anything
  (cleanup).
---

# Where files go

Runs: this session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

The rule: ADR 0096 (docs/adr/0096-knowledge-repo-is-the-shareable-study-base.md), docs/manual/store-and-machine.md "Where a file goes"; the folders: indemma-knowledge `README.md` "Where things live" and `keep/README.md` (`tools/store_paths.py keep|knowledge|storage` print the paths here).

Ask in this order; the first yes decides:
1. **Does the game, the bake or a tool read it?** → Indemma (git): `data/`, `src/`, `bake/`, `tools/`. A ticket, ADR, contract, manual page, or a study of Indemma itself (performance, bake, rendering, `docs/perf/`) also lives in Indemma.
2. **Is it a release or runtime file too big for git (packs, maps, the baked world)?** → the store, only through `tools/store.sh push` (indemma-store-and-machine); never edit `indemma-store` by hand. The store is the **library** (every installed file, private); whether a file ships is its line in the **release set** `data/release/<pack>.txt` (`tools/assets.py add|reserve|retire`, skill indemma-manage-assets), per file; a file whose licence forbids redistributing it is **closed** (`redistribution_allowed: false` in `data/asset-provenance.json`) and ships only inside built packs (ADR 0193, 0196, 0197; the planned public and closed repositories: ADR 0198).
3. **Is it knowledge a reader can use (a game or lore study: question, method, prompts, results, write-up, the pictures that show a finding; a picture batch's prompts)?** → indemma-knowledge, from the study's start (research). Pictures sized to show the finding, no file over 50 MB, no secrets, no machine paths.
4. **Did it cost money or the user's time, and cannot be made again (Meshy/Tripo jobs, picture inboxes, the picture library, readings runs, bought kits, rejects, files over 95 MB)?** → `keep/`, in its folder (`meshy/`, `tripo/`, `tripo-studio/`, `images/`, `image-batches/<date>-<name>-inbox/`, `readings-runs/`, `archive/`). Never delete anything there without the user.
5. **Can a command make it again (bakes, trials, captures, test runs, logs, dumps, worktrees)?** → `storage/`, in a folder named for the ticket or job (`storage/<ticket-or-topic>/`); short-lived files in `storage/tmp/` (shared by every session and the laptop: name yours so they can be found). Your own working notes and throwaway scripts: the session's scratchpad.

**Picture batches** (decided 2026-12-01 from docs/current/model-process.md, skills.md review finding 8): the prompts are
indemma-knowledge `generations/image-batches/<date>-<name>-chatgpt.md` (rule 3); the user's pictures go into the inbox
beside them, `generations/image-batches/<date>-<name>-inbox/` (gitignored), and after `img.py import` the inbox moves to
`keep/image-batches/` (rule 4). `docs/image-batches/<date>-<name>/` in the user's main checkout holds only the paste copy
(BATCH.md) and reference pictures for the user: untracked, never on a branch, removed by the batch's maker once its
pictures are imported (the 7 pictures tracked in f08331d6c are the exception, not the pattern).

Never kept: finished run output (a done map-edit batch, a before/after census dump, a run's manifests). What lasts is the finding, written in the study, the ticket or the overlay entry's origin; the run's files stay scratch.
Owned by tools, never by hand: `storage/release-keep/` (the release snapshots, pruned by `bake/snapshots.py`), `storage/packages/` and `storage/jobs/` (landings and job records), `.godot/` import caches (`tools/import_cache.py`).
When a finding leans on files in `keep/` or `storage/`, its README names them (relative to the folder that holds the checkouts: `keep/...`, `storage/...`).
