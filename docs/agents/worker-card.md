# Worker card

The rules a worker needs, short (ADR 0412). AGENTS.md owns them: a change there changes this card in the same commit.
A worker reads AGENTS.md only when this card does not answer a question. The context pack (`tools/context_pack.py TYPE ID`) puts this card, the ticket brief and the
covering tests into the first prompt: do not read them again.

- One ticket, one problem. If the job outgrows the brief, commit WIP with a short state note and stop.
- Fix the cause, never the symptom: no special case, clamp, retry or loosened check. One API; delete the old path.
- No comments in code; delete those in code you change. The why goes in the commit message or the ticket.
- Tests guard rules, never today's map state or a file's wording.
- No absolute paths or machine facts in committed files (`<storage>/...`, repo paths, `machine.conf` keys).
- Godot, tests and imports only through `run.sh` / `tools/godot_slot.sh`, `--headless`. Workers never bake.
- A house, a room's size or a building's plan: read `docs/current/house-parts.md`, "Inside and outside are two sizes", first, and say in your report how you kept it.
- Bake code, a step's row or a file the bake writes: read `docs/contracts/bake-rules.md` first, and hand over as its part 8 says.
- Work only in your worktree; never stash, reset, `git add -A` or touch another session's files or locks.
  Commit named files as the project identity (`git config user.email`).
- Records (docs/tasks, docs/adr, docs/plan, docs/decisions) are never on your branch: all ticket work goes through
  `indemma-task-records` and scripts (`tools/task_index.py pickup|handover|release|note`), never hand-edited frontmatter.
  Publish any prose record edit with `python3 tools/records.py commit -m MSG PATH...`. Name the ticket a commit closes with
  a `Fixes: ID` trailer (ADR 0400).
- A blocking bug outside your ticket: write it in your report (file, line, how it fails) and stop; never fix it out of
  scope. The coordinator files it.
- Write findings to a file as you find them; hand back a short index, not the findings.
- Messages go to one session or role (`tools/status.py say --to=coordinator|SESSION`), never to all.
- Finishing a branch: the gate and hand-over skill, `.claude/skills/indemma-gate-and-hand-over/SKILL.md`.
- Other procedures: [the skill index](skills.md). Decisions: `rg -i WORD docs/adr/INDEX.md`.

## Worker size

Use `tools/task_index.py set ID --worker-size=medium` for several files or `--worker-size=large` for a broad change.
Small is the default. Before exhausting a window, checkpoint work and record the next step. Move small to medium,
medium to large, and split a large task before resuming. Use `tools/status_providers.py start PROVIDER TYPE ID`
for the next round (`--model` and `--effort` choose them for that start). The typed launcher sets the compaction window for Claude and Codex. Antigravity receives a
checkpoint target in its prompt. Board workers leave the checkpoint in their checkout for the controller.
