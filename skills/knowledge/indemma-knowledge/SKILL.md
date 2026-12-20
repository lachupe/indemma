---
name: indemma-knowledge
disable-model-invocation: true
description: >-
  What the knowledge repo (indemma-knowledge) holds, its folders, and how to find what is already known before new
  research. Use before a study, a reading run, a census or a proposal, when asked "do we know", "was this studied",
  "where is the study on", or when deciding whether a file belongs in the knowledge repo or in Indemma.
---

# The knowledge repo

Runs: this session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

The checkout sits beside Indemma: `python3 tools/store_paths.py knowledge` prints it (`MUME_KNOWLEDGE_REPO` overrides).
Its README is the authority on layout and rules (ADR 0094, 0096); where files go in general: skill indemma-where-files-go.

**What goes in.** Knowledge a reader can use, kept whole and private: findings with the pictures that show them,
the prompts and briefs given to sessions and reading agents, reading runs' write-ups, scrapes (pointers), censuses,
measurements with their scripts, proposals and reviews, generation records (picture and model prompts with reasons).

**What stays out.** Raw run output, dumps and manifests (`storage/`, removed once the finding is written); paid or
unremakeable sources (`keep/`); anything the game, the bake or a tool reads (Indemma: link it, never copy it);
Indemma's own engineering studies (Indemma `docs/`); large binaries (the store); secrets and machine paths
(write `storage/...`, `keep/...`, `indemma/...`). No file over 50 MB; pictures sized to show the finding.

**Folders.**

| Folder | Holds |
|---|---|
| `readings/` | reading runs over the room texts and place studies, one folder per study (`<topic>-<date>/`), gem studies |
| `proposals/` | designs derived from readings; review notes in `proposals/reviews/` |
| `census/` | topic censuses over the map |
| `measurements/` | map measurements and the scripts that made them |
| `studies/` | other game studies (loading, one-off questions) |
| `mapedits/` | the user's verdicts on map edits |
| `generations/` | `image-batches/<date>-<name>.md` picture prompts, `item-images/` runs |
| `prompts/` | briefs and prompts, `<topic>-<date>.md`, each listed in `prompts/README.md` |
| `scrapes/` | pointers to the MumeDB scrape |

`INVENTORY.md` records what came in and from where; `SHARING-REVIEW.md` what a public extract still needs.

## Find before redoing

1. Fetch first so you read origin's main, not a stale one: `git -C "$(python3 tools/store_paths.py knowledge)" fetch -q`.
2. Search the words of the question across the repo and its branches:
   `rg -i WORD "$(python3 tools/store_paths.py knowledge)"` and `git -C ... log --all --oneline -i --grep=WORD`
   (unpublished work sits on branches such as `readings/...`, `notes/...`, `generations/...`).
3. Read the matching study's README (date, ticket, question, method, result, raw files) and any summary beside it
   (e.g. `readings/<topic>-summary.md`); check `INVENTORY.md` and `prompts/README.md`.
4. Also look in Indemma: the ticket (`tools/status.py brief ID`), `rg -i WORD docs/adr/INDEX.md`, and `keep/readings-runs/`.
5. A study that answers the question is reused and cited; one that half answers it is extended in its own folder,
   not started again. Only an open question becomes a new study (skill indemma-research), filed with
   indemma-file-knowledge.
