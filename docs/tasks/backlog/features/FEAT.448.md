---
id: "FEAT.448"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted release list and the two finds tickets)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.448 — Indemma: rename the repositories and start the public ones with fresh history
## Goal and scope

ADR 0192 named the project Indemma; FEAT.441 changes only what players see and leaves "repositories ... until their
own tickets": this is that ticket. The user (2026-11-30): the public repositories get fresh history and indemma-*
names at once; account and character names stay. Before the game repository goes public (FEAT.440: in about one or
two weeks), every repository gets its Indemma name, the public ones start with a fresh history, and every machine and
session switches over in one freeze.

In scope: the game repository (fresh history, new name), indemma-libs (copied with its commits as indemma-libs, since
MMapper pins one of them), the store and the knowledge repository (renamed in place, history kept, private), MMapper's
`.gitmodules` URL, the names inside the code and tools (`tools/rename_repos.py`), every checkout and worktree on both
machines, the ticket refs. Not in scope: the player-facing names (FEAT.441), the asset repositories' creation
(FEAT.440 step 9, timed with this), the local folder names (`~/mume`, `indemma-*` worktrees) unless the user asks.

## Acceptance

- Every repository has its Indemma name; the public ones hold no history from before the switch.
- Every session lands, gates and pulls the store on the new names; nothing still pushes to an old name.
- The ticket and ADR numbers continue (no ID reused): the re-seed check (runbook step 5) covers the ADR refs
  (`refs/tickets/ADR.NNNN`, INDEX.md) as well as the ticket prefixes and prints, for every prefix, a number above every
  existing id, before any session runs `new` or `reserve` on the new origin.
- The first public commit's tree, audited whole (not the diff), has no home path, host name or account name outside an
  allowlist (`tests/test_project_audit.py` over the whole tree); decided per class: task records with home paths
  (rewritten to `<storage>/...`, or the backlog kept private), generated-asset JSON, tool defaults (read `TEST_HOST`).
  The character name Idwar stays on purpose (the user: "account and character names stay").
- Commit SHAs named in docs, tickets, skills, CHANGELOG and gate records refer to the old repository, kept as a private
  archive under its old name; one line in the public README/AGENTS says so. Gate records and in-flight branches do not
  cross the freeze.
- Stays under the old name on purpose: only what `tools/rename_repos.py --names` prints as kept (FEAT.441; the user,
  2026-12-01: "Do all at once. Less issues"): the Cloudflare names, links into the old repository, MMapper's branch,
  history and the fallbacks. The internal names, the skills (FEAT.452, `--skills`, which `--names` implies) and the
  folder names change in the same freeze; each machine renames its folders when it likes, the code finds the old ones.
  The fff server names and the agents' memory folder path are outside the repositories (per machine).
- Runbook step 0: both machines reachable and one named coordinator session runs it.

## Validation

The runbook's checks after the switch (a landing, a gate, a store pull and a release build on the new names), and a
search of the code and docs for the old repository names.

## Decisions and evidence

- 2026-11-30, the user: fresh history plus indemma-* names at once, for the public repositories; account and character
  names stay. ADR 0192 (the name), ADR 0198 (indemma-assets public, indemma-closed private, the library = the store
  renamed, private).
- 2026-12-01, the user: the whole name at once, internal names included ("Do all at once. Less issues"), historic docs
  stay ("Docs, the historic ones can stay as they are"): scope, quotes and what stays in FEAT.441; runbook step 3 runs
  `rename_repos.py --names --siblings` (branch prep/indemma-names).
- 2026-12-01, the user: file a ticket for the rename and the clean start (searched first: none covered it; FEAT.441
  is player-facing only, FEAT.440 step 9 waits on it).
- Prepared, not run: branch prep/indemma-repos @ f29dea058 (`tools/rename_repos.py`, dry run by default, with tests);
  runbook: [docs/tasks/indemma-repos/runbook.md](../../indemma-repos/runbook.md) (freeze, snapshot, new repositories,
  switch-over on both machines; moved from the scratch audit 2026-12-01).
- 2026-12-01, organization review (`<storage>/reviews/2026-12-01/orga.md` finding 5): the acceptance lines on the
  whole-tree audit, the SHAs, the counters, the "stays Indemma" list and step 0 added. Still open from it: an ADR for the
  decided part (5a) and a goal row or an explicit "later" from the user with P1 if the date stands (5b).
- Open, each a question for the user at go time (the runbook's assumptions): (1) the game gets fresh history in a new
  repository, and its final name; (2) indemma-libs copied with its commits into indemma-libs; (3) the store and the
  knowledge repository renamed in place, history kept, both private; (4) MMapper keeps its name and history, only its
  `.gitmodules` URL changes; (5) the ~2050 `refs/tickets/*` are not carried over but re-seeded. Owed by the Assets
  session: the indemma-assets / indemma-closed names for the name map.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none (prep/indemma-repos prepared: the tool, its skills mode and the release URL default)
Implemented: the plan (this record), the rename script and the runbook (not run)
Validation: none
Next action: on the user's go: the open decisions, then the runbook's freeze (with FEAT.452's `--skills` in step 3)
Blockers / unverified: the user's go; the asset repository names

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted release list and the two finds tickets). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
