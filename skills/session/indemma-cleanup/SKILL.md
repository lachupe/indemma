---
name: indemma-cleanup
disable-model-invocation: true
description: >-
  Free disk and remove what this session left behind in Indemma: landed worktrees and branches, their storage/tmp
  scratch, finished trial and gate run folders, the Godot import cache, stopped background jobs. Use for "clean up",
  "free space", "no space left", "remove old worktrees", after a LANDED reply, or at the end of a session.
---

# Cleanup

Runs: this session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

**The coordinator, after every landing** (the user, 2026-12-06: "Add task to clean up disk after each bake landing, all
worktrees, scratch files, temp files etc" / "In the skill"): run steps 1-5 over the whole test machine, not only its own
work. `tools/land.sh` itself runs `python3 -B tools/worktree_sweep.py --apply` after each landing (the user, 2026-12-28): every
worktree whose branch adds nothing to origin/main, with no dirty files, no unpublished record, no process in it and four
idle hours goes with its local branch, whichever session made it. Its lines in the landing log ("sweep: stays: ...") name
the worktrees that still hold work: ask each owner once to push or clear it. Its scratch under `storage/tmp/<agent>/<session>/<ticket>`
goes with it (`python3 tools/sweep_scratch.py sweep --ticket=ID --apply` or `--session=NAME --apply`). Then the tool
logs (`~/.local/share/indemma-tools/logs`, INDEMMA_TOOL_LOGS: closed logs over 1 GB cut to head and tail samples, the
owner told why the run looped), finished gate run folders (`python3 tools/sweep_scratch.py sweep --dead-gates --apply`), and
`import_cache.py dedupe --all-worktrees --apply`. Unlanded worktrees stay. Report freed space with `df -h /` before and after.

Rules: AGENTS.md "Integrate" (never remove another's worktree or lock; delete nothing in keep/; storage/ is scratch); docs/manual/landing.md ("land.sh --cleanup").

Where each kind of file belongs, and so what may go: the indemma-where-files-go skill. Only what you can tie to your own work. When in doubt, ask the owner (the coordinator, the session named in the worktree's branch, the other machine's agent over the channel) and leave it.

1. Look first: `git worktree list`, `git status --short` and the branch of each candidate. A worktree is yours to remove only when its branch is landed (`git merge-base --is-ancestor BRANCH origin/main`, or the coordinator said LANDED) and it has no dirty files. A handed-over branch keeps its worktree until LANDED: the coordinator's land.sh runs in it.
2. **After LANDED, remove your own worktree at once**: from a checkout you are keeping, `git fetch origin main && python3 -B tools/worktree_sweep.py --idle-hours=0 --only=PATH --apply`. A session that was started inside the worktree cannot remove it ("a process works in it"): leave it clean and pushed, the next landing takes it. It takes the worktree, its bake store, its records copy and its local branch, or says what still holds it: commit and push what is worth keeping, publish the records, then run it again. Never force it. Work that will not land: push the branch, then `python3 -B tools/worktree_remove.py PATH`. A worktree that must stay although landed: `git worktree lock PATH --reason WHY`. Never delete a remote branch the coordinator did not land.
3. Its scratch in `storage/tmp/<agent>/<session>/<ticket>` (about 7 GB per landed worktree on the test machine): inspect with `python3 tools/sweep_scratch.py list` and sweep only folders tied to that landed ticket/session or dead gate runs (`python3 tools/sweep_scratch.py sweep --dead-gates --apply`, `--ticket=ID --apply`, `--session=NAME --apply`; dry-run without `--apply`). Never bulk-delete by age, never scripts or unknown folders; never touch another machine's live helper folders.
4. Defer cache cleanup until the whole package or bake ends, including Python steps. Prune and dedupe writes take the bake lock and return 75 if busy. Never bypass it.
   The Godot import cache: `python3 tools/import_cache.py report --all-worktrees`, then `prune --dry-run` before `prune`; `dedupe --all-worktrees --dry-run` before `--apply`.
5. Tool-owned folders are pruned by their tools, never by hand: `storage/packages/`, `storage/jobs/`.
6. Never delete anything in `keep/` (paid, unremakeable sources). Never delete another session's lock, claim or job record; release your own claims (`tools/claim.sh --release`).
7. Background jobs and workers you started: stop them (TaskStop) when their work is handed back; never `pkill -f`.
8. Disk full ("no space left on device"): deletes still succeed while writes fail; free your own scratch first, then report what else is big and whose it is.
9. Say what you removed (paths and sizes) and what you left and why. A coordinator closing a landed session also archives it with a 3-line summary (docs/COORDINATOR.md "5. Workers").
