# 0514 — The knowledge repository holds game and lore studies, stays private and whole
Status: accepted
Date: merged 2026-12-21; decisions 2026-11-25   Decided by: the user
Tags: process, docs, repositories

## Evidence
> knowledge repo is not text only. It's more of a knowledge only. (0094)
> docs should be split a bit between purely mume3d things and studies (performance) and pure game and lore studies. (0096)
Relayed on 2026-11-25: "mume3d-knowledge stays PRIVATE and whole." (0141)

## Context
A review found about 30 MB of studies in the game repository and finished run output in the knowledge repository (0096). A
sharing review found MUME room sentences in some 215 bulk files, an open copyright question (0141).

## Decision
- **The knowledge repository** (`mume3d-knowledge`) holds game and lore studies: for each, how it was performed (question,
  method, prompts), what came out (results, overviews, write-ups) and the pictures that show a finding. A reader outside
  the project must be able to follow it (from 0094, 0096). A study goes there from its start (from 0094).
- **The game repository's `docs/`** keeps what is about the project: setup, manual, contracts, current docs, ADRs, agent and
  pipeline docs, engineering studies such as performance (`docs/perf/`). Tickets stay in the project. What the game or the bake reads stays
  there too (from 0094, 0096).
- **storage/ or keep/:** if a command can make it again, `storage/`; if it cost money or the user's time and cannot be remade,
  `keep/` (from 0096). Run dumps, bulk captures, logs and scratch go to storage, raw art sources to `keep/` (from 0094; ADR 0024).
- **Finished run output is not knowledge.** A map-edit batch, a census before and after or a generation run is kept only as the
  finding it produced, in a study's write-up, the ticket or the overlay entry's origin. Its specs, dumps and manifests are
  scratch and leave the repositories (from 0096).
- **The repository stays private and whole.** Nothing is dropped or cut from it to make it shareable. Anything public is a
  separate extract repository, made by the checklist in its `SHARING-REVIEW.md`: no absolute paths, no secrets, quoted MUME
  text and MumeDB pictures checked, fresh history (from 0141).
- Older provenance strings in `data/` that cite `docs/image-batches/`, `docs/gem-studies/` or `docs/statues/` stay as written,
  since changing them would move bake inputs. They resolve in the knowledge repository under `generations/image-batches/`,
  `readings/gem-studies/` and `proposals/statues/` (from 0096).

## Why
The line is what the material is, not its file type (0094). Scratch kept after a run adds nothing a reader can use (0096).

## Consequences
Skills indemma-knowledge and indemma-where-files-go. Picture inboxes sit beside their batch in the knowledge checkout
(gitignored) and are kept in `keep/image-batches/` (0096).

## Replaces
- 0094: carried whole.
- 0096: carried, except that the repository "might be freely shared sooner": replaced by 0141. Dropped as finished work: the
  moves of 2026-11-25. Its open question on another ticket tool was answered by 0306 (considered, not taken) and 0400.
- 0141: carried whole.

## Sources
ADRs 0094, 0096, 0141.
