# MUME workspace navigation

This directory contains separate Git repositories and worktrees. Before work,
identify the requested repository and read its own `AGENTS.md`; if it has no
AGENTS yet, read its `CLAUDE.md` explicitly as a temporary fallback. Do not assume
instructions for one repository apply to another.

- Client: `indemma/` or `mume3d/`. Mapper/protocol: `MMapper/`.
- In the client checkout start at `AGENTS.md` and run `tools/status.py brief` for ticket and topic entry points.
  All project messages and topic handovers use the status board.
  The topic lead keeps discussion with the user and one current plan on the ledger. Use the client's
  `indemma-track-check` at resume, after steering, before dispatch and after landing or review.
  Preserve the active outcome and next step when the conversation branches.
- Editing in another worktree: read that worktree's instructions and inspect its
  branch/dirty paths before editing. Run Git commands in that repository.
- Do not recursively read instruction files, handovers or backlogs in all worktrees.

<!-- The real workspace file adds private sections after this (machines, working with the user); keep them in the
     workspace copy only, dated, never in this example. -->
