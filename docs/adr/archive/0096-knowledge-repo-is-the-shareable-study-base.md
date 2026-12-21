# 0096 — mume3d-knowledge is the shareable base of game and lore studies; mume3d keeps its own docs and tickets
Status: superseded by 0514
Date: 2026-11-25   Decided by: the user
Tags: process, docs, repositories

## The user's words
> mume3d-knowledge is supposed to the knowledge base, which stores information about studies - how they were performed (including prompts and what were the results, including overviews and MD documents)
> This repo might be freely shared sooner then the rest.
> But it has to make some sense.

> docs should be split a bit between purely mume3d things and studies (performance) and pure game and lore studies.
> Game and lore belong to knowledge repo

> Why do we store something like mapedit batch after it was done?
> And similar scratch files?

> The tasks and ticket system i would propose to keep in mume3d

> Yes, move them

> And write down this as decisions and if needed in agents.md

## Context
A review of the three repositories on 2026-11-25 found about 30 MB of studies in mume3d's `docs/`
(`image-batches/`, `gem-studies/`, `reviews/`, `statues/`, `relief/`, several `docs/tasks/` study folders), while
mume3d-knowledge held finished map-edit batch specs, before/after census dumps and picture-run manifests copied in
by the first fill (2026-10-24, "store everything").

## Decision
- **mume3d-knowledge** is a knowledge base of game and lore studies that can be shared on its own: for each study,
  how it was performed (question, method, the prompts given), what came out (results, overviews, Markdown write-ups)
  and the pictures that show a finding. A reader outside the project must be able to follow it.
- **mume3d `docs/`** keeps what is purely about mume3d: setup, manual, contracts, current docs, ADRs, agent and
  pipeline docs, and engineering studies such as performance.
- **Tickets** (`docs/tasks/backlog`, `TODO.md`, `tools/task_index.py`) stay in mume3d.
- **keep/ or storage/:** if a command can make it again, it is `storage/` (scratch); if it cost money or the user's
  time and cannot be remade, it is `keep/` (proposed in the review and taken with the user's "Yes, move them" and
  "write down this as decisions", 2026-11-25).
- **Finished run output is not kept as knowledge.** A map-edit batch, a census before/after or a generation run is
  kept only as the finding it produced (in a study's write-up, the ticket, or the overlay entry's origin); its specs,
  dumps and manifests are scratch and leave the repositories (git history keeps what was committed).

## Why
The knowledge repository may be shared before the rest, so it has to make sense on its own; scratch kept after a
run is done adds nothing a reader can use.

## Consequences
- Refines 0094 (knowledge only): the line now also runs by subject (game and lore in knowledge, mume3d's own
  engineering in mume3d) and excludes finished run output.
- To move: game and lore studies from mume3d `docs/` to mume3d-knowledge; picture inboxes of `docs/image-batches/`
  are raw sources (0024) and go to `keep/`, their prompts and notes with the study they belong to
  (`tools/meshy_kit/install.py` reads that folder and follows the move).
- To prune in mume3d-knowledge: `mapedits/`, before/after `census/` dumps and `item-images/` manifests that carry no
  finding; engineering measurements go to mume3d `docs/perf/`.
- Before it is shared: no absolute machine paths, no secrets, and a check on quoted MUME room text and MumeDB images.
- Done on 2026-11-25: the moves above (mume3d branch `org/0096-moves`, mume3d-knowledge branch `org/0096-moves`);
  `tools/gem_study.py` reads and writes the studies in the knowledge checkout (`tools/store_paths.py knowledge`); picture
  inboxes sit beside their batch in the knowledge checkout (gitignored) and are kept in `keep/image-batches/`.
- Older provenance strings in `data/` (picture library, things, overlays) that cite `docs/image-batches/`,
  `docs/gem-studies/` or `docs/statues/` are left as written (changing them would move bake inputs); they resolve in
  mume3d-knowledge under `generations/image-batches/`, `readings/gem-studies/` and `proposals/statues/`.
- Open: whether the ticket records move to an agent ticket tool such as beads.

## Sources
The user in the ThinkPad organisation review session, 2026-11-25; mume3d-knowledge README.md; ADR 0024, 0094.
