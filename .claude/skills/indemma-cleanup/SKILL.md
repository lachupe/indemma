---
name: indemma-cleanup
description: >-
  Free disk and remove what this session left behind in Indemma: landed worktrees and branches, their storage/tmp
  scratch, finished trial and gate run folders, the Godot import cache, stopped background jobs. Use for "clean up",
  "free space", "no space left", "remove old worktrees", after a LANDED reply, or at the end of a session.
---

# Cleanup

Runs: this session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Rules: AGENTS.md "Integrate" (never remove another's worktree or lock; delete nothing in keep/; storage/ is scratch); docs/manual/landing.md ("land.sh --cleanup").

Where each kind of file belongs, and so what may go: the indemma-where-files-go skill. Only what you can tie to your own work. When in doubt, ask the owner (the coordinator, the session named in the worktree's branch, the other machine's agent over the channel) and leave it.

1. Look first: `git worktree list`, `git status --short` and the branch of each candidate. A worktree is yours to remove only when its branch is landed (`git merge-base --is-ancestor BRANCH origin/main`, or the coordinator said LANDED) and it has no dirty files. A handed-over branch keeps its worktree until LANDED: the coordinator's land.sh runs in it.
2. Remove: `git worktree remove PATH` (never `--force` on dirty files), then `git branch -d BRANCH` (lowercase -d: refuses an unmerged branch). Then `git worktree prune`. Never delete a remote branch the coordinator did not land.
3. Its scratch in `storage/tmp` (about 7 GB per landed worktree on the test machine): only folders you can tie to that worktree or your own finished runs (gate and test run folders whose process is dead, your named trial bakes). Never bulk-delete by age, never scripts or unknown folders; never touch another machine's live helper folders.
4. The Godot import cache: `python3 tools/import_cache.py report --all-worktrees`, then `prune --dry-run` before `prune`; `dedupe --all-worktrees --dry-run` before `--apply`.
5. Tool-owned folders are pruned by their tools, never by hand: `storage/release-keep/` (release snapshots, `bake/snapshots.py`), `storage/packages/`, `storage/jobs/`.
6. Never delete anything in `keep/` (paid, unremakeable sources). Never delete another session's lock, claim or job record; release your own claims (`tools/claim.sh --release`).
7. Background jobs and workers you started: stop them (TaskStop) when their work is handed back; never `pkill -f`.
8. Disk full ("no space left on device"): deletes still succeed while writes fail; free your own scratch first, then report what else is big and whose it is.
9. Say what you removed (paths and sizes) and what you left and why. A coordinator closing a landed session also archives it with a 3-line summary (docs/COORDINATOR.md "5. Workers").
