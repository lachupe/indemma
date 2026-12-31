---
name: indemma-research
disable-model-invocation: true
description: >-
  Run a study for Indemma from question to recorded finding: a game or lore study (rooms' words, places, lore, a
  census), a reading run through the Batch API, a web or source search, or an engineering study. Use for "study",
  "research", "find out", "read the rooms", "census", "compare options", "a reading run", "ask Fable", or before a
  design that needs evidence.
---

# Research

Runs: counts and reads in this session; the design or review half by a fresh adviser (Opus, high effort; Fable for a call that stops a ticket) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Where it is kept: ADR 0096 and the indemma-where-files-go skill. Reading runs: `tools/claude_batch.py` header; the gem-study pattern: `tools/gem_study.py`; land readings: docs/manual/readings-land.md.

1. **Question and price first** (AGENTS.md principle 3): write the question, what would answer it, the method, the workers and model (Sonnet for bounded reads, Opus for design or diagnosis), the rough time and any money. Check the question is still open against today's main and the ADR index before asking anything.
2. **Reuse before running** (skill indemma-knowledge): look in indemma-knowledge (`INVENTORY.md`, `readings/`, `census/`, `proposals/`) and `keep/readings-runs/` for a study that already answers it. Never drop a read row or a look word, even if nothing draws it yet.
3. **Open the study folder at the start**, in indemma-knowledge (game and lore) or Indemma `docs/` (Indemma's own engineering): a README with date, ticket, question, how it was done, what came out, where raw files live. One topic per folder.
4. **Method**:
   - Rooms and the map: read the rooms' own words and both rooms of each way; counts from the repo's census tools (`tools/*_census.py`, `.gd` probes) or a short script in the scratchpad, never by guess.
     For a place study, [connect clues across rooms](../../map/indemma-looksmaxing/references/read-and-study.md#connect-facts-before-choosing-assets)
     on the first reading, including views beyond the exits. Carry the relationships into the finding.
   - Many reads by a model: a run folder for `tools/claude_batch.py` (made by the job tool, e.g. `model_writeup.py prepare`, `gem_study.py prepare`), `estimate RUN`, then a pilot `submit RUN --limit N --yes` only after the user's yes to the price; `status`, `fetch`, then the job tool's `store` checks every answer (verbatim quotes, known keys). Raw runs go to `keep/readings-runs/`.
   - The web or outside sources: say what is a source and what is an estimate; quote, do not paraphrase numbers.
   - A design call that would stop a ticket: a Fable adviser (model `fable`); record "decided by Fable, DATE".
5. **Write the finding** in the study's README or write-up: the answer, the evidence (counts, quotes, a few sized pictures), what is unsure, and what it changes. In game terms for the user (what the player sees).
6. **Land it where it acts**: a result touching only docs or files neither the bake nor code reads lands directly, text-only (`tools/land.sh --no-tests`, ADR 0057), no package (ADR 0204); a new ticket (skill indemma-task-records) or a ticket's notes; a user decision as an ADR on `ledger` at once (ADR 0400); data the bake reads in Indemma. File and publish the knowledge repo's part with skill indemma-file-knowledge; Indemma changes go through gate-and-hand-over.
7. **Leave no scratch behind**: the run's dumps, manifests and trial files stay in `storage/` or the scratchpad and are removed when the finding is written (cleanup). Nothing in `keep/` is deleted.
