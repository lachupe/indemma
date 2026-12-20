---
name: indemma-file-knowledge
disable-model-invocation: true
description: >-
  File a study, a reading run's write-up, a prompt or a census in the knowledge repo, commit it on a branch and
  publish it to origin's main with tools/knowledge_push.sh (fast-forward only). Use when a study or reading is done,
  when asked to "file", "commit", "save the study", "push the knowledge repo" or "publish the reading".
---

# File and publish knowledge

Runs: this session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).
What belongs and which folder: skill indemma-knowledge. The study itself: skill indemma-research.

## File

1. **Branch.** In the knowledge checkout (`K="$(python3 tools/store_paths.py knowledge)"`), never commit on a branch
   another session is using: `git -C "$K" fetch -q && git -C "$K" switch -c KIND/TOPIC-MMDD origin/main`, KIND one of
   `readings`, `proposals`, `census`, `generations`, `notes`, `findings`. A second session works in its own worktree
   (`git -C "$K" worktree add`), never in one with another's changes.
2. **Folder.** One topic per folder, named `<topic>-<date>` (e.g. `readings/bree-2026-12-18/`), with a README:
   date, ticket, question, how it was done (method, model, prompt file), what came out, what is unsure, and where raw
   files live (`keep/...`, `storage/...`, relative to the folder that holds the checkouts).
3. **Prompts** go to `prompts/<topic>-<date>.md` and get a line in `prompts/README.md`; a picture batch's prompts to
   `generations/image-batches/<date>-<name>.md`. A prompt Indemma's tools read stays in Indemma and is linked.
4. **Pictures**: the few that show the finding, JPEG or PNG, sized for reading; bulk captures stay in `storage/`.
5. **Check before committing**: no secrets, no machine paths
   (`git -C "$K" diff --cached | grep '^+' | grep -E '/(home|tmp)/'` is empty), no file over 50 MB, nothing a tool reads.
6. **Commit** named files only (never `git add -A`), as the project identity (`git -C "$K" config user.email`), the
   message naming the ticket and what the study found.

## Publish

`tools/knowledge_push.sh BRANCH` (from an Indemma checkout) fetches, rebases main's local commits onto origin/main,
fast-forwards main to BRANCH (local, else `origin/BRANCH`) and pushes main without force; with no BRANCH it publishes
the local main's commits. It refuses, with nothing pushed: changes in the tree that holds main, a rebase with
conflicts (aborted), a BRANCH that is not a fast-forward of main, anything origin takes only by force. On "not a
fast-forward": `git -C "$K" rebase origin/main BRANCH`, check the result, run it again. It never moves the branch the
checkout has out. Afterwards the branch may be deleted; cite the study by its path on main in the ticket or ADR.
