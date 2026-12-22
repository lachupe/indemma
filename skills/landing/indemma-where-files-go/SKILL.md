---
name: indemma-where-files-go
disable-model-invocation: true
description: >-
  Decide where a Indemma file belongs: the repo (what the game, bake and tools read; tickets; Indemma's own docs),
  indemma-knowledge (game and lore studies, prompts, findings), the store (the library of packs, its release set and closed files), keep/ (paid or
  unremakeable sources), storage/ (scratch), or a session's scratchpad. Use before saving any output, a study, a run's
  results, a download, pictures or a big file, when asked "where do I put this", and before deleting anything
  (cleanup).
---

# Where files go

Runs: this session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Use [where a file goes](../../../docs/manual/store-and-machine.md#where-a-file-goes) for the repository,
its owner and the command that locates it. Check the destination branch before writing.

- Shared C++ parsing, protocol and core changes go to indemma-libs. The separate mapper's adapters belong
  in MMapper. Game code, the map seed, reviewed data, tickets, decisions and engineering docs go to Indemma.
- Publish large installed files only through `tools/store.sh`. The library is private. The release set is
  `data/release/`. Follow indemma-manage-assets for inclusion and redistribution.
- Put game and lore research in private indemma-knowledge from the start. Include the method, prompts,
  findings and useful pictures under 50 MB. Keep secrets and machine paths out. Public sharing requires
  a separate reviewed extract (ADR 0141).
- Preserve irreplaceable sources, paid jobs and raw runs in `keep/`. Reproducible outputs go to `storage/`.
  Temporary and scratch files go under `storage/tmp/<agent>/<session>/<ticket>` (resolved automatically into `$SCRATCH` and `$TMPDIR` by `tools/machine.sh` and `tools/store_paths.py scratch`) so finished sessions and tickets can be swept cleanly with `tools/sweep_scratch.py`.
  Board tools own live events and messages in indemma-status. Never edit its files manually.

**Picture batches** (decided 2026-12-01 from docs/current/model-process.md, skills.md review finding 8): the prompts are
indemma-knowledge `generations/image-batches/<date>-<name>.md` (rule 3); the pictures Codex renders (or the user's, from the ChatGPT app) go into the inbox
beside them, `generations/image-batches/<date>-<name>-inbox/` (gitignored), and after `img.py import` the inbox moves to
`keep/image-batches/` (rule 4). `docs/image-batches/<date>-<name>/` in the user's main checkout holds only the paste copy
(BATCH.md) and reference pictures for the user: untracked, never on a branch, removed by the batch's maker once its
pictures are imported (the 7 pictures tracked in f08331d6c are the exception, not the pattern).

Never kept: finished run output (a done map-edit batch, a before/after census dump, a run's manifests). What lasts is the finding, written in the study, the ticket or the overlay entry's origin; the run's files stay scratch.
Owned by tools, never by hand: `storage/packages/` and `storage/jobs/` (landings and job records), `.godot/` import caches (`tools/import_cache.py`).
When a finding leans on files in `keep/` or `storage/`, its README names them (relative to the folder that holds the checkouts: `keep/...`, `storage/...`).
