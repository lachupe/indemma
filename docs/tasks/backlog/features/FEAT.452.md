---
id: "FEAT.452"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Release build"
---

# FEAT.452 — Indemma: rename the 34 indemma-* skills in the rename freeze
## Goal and scope

The user (2026-12-01): "Renaming - we also have to rename the skills now :(". FEAT.448 kept the 36 (now 34) `indemma-*`
skill names out of the repository rename ("each changes only by its own ticket"): this is that ticket. Every skill under
`.claude/skills/indemma-*` gets an `indemma-*` name in the same freeze as FEAT.448, together with every mention: skills,
AGENTS.md/CLAUDE.md, docs, tickets' live text (not history), tools that print skill names, the workspace AGENTS.md on both
machines and the agents' memory files on both machines.

## Acceptance

- No `indemma-<skill>` name left in `.claude/skills/`; a search of the tree finds the old names only in history records.
- A test lists the skill folders and fails on a name the docs mention that no folder has (and the reverse).
- Every session restarts after the freeze (start-session reads the new names).

## Validation

`tests/test_skills_*` plus the new name check; quick gate; text-only landing in the FEAT.448 freeze.

## Decisions and evidence

- 2026-12-01, the user: rename the skills too (quoted above). Timed with FEAT.448 (after the ticket, orga and assets clean-up the
  user asked for first). A mechanical rename: script it (map old->new, sed over the tree), no hand edits.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none (branch prep/indemma-repos: `tools/rename_repos.py --skills`, prepared, not run)
Implemented: `rename_repos.py --skills` (dry run by default): git mv every `.claude/skills/indemma-<x>` to `indemma-<x>`
with its `.agents/skills` link, the `name:` line, and every mention of a real skill folder's name in current files
(history, ADRs, closed records untouched; `--skills-also=FILE` for the workspace AGENTS.md and the memory files);
`tests/test_agent_skills.py` fails on a skill named in AGENTS.md/CLAUDE.md/docs/skills with no folder.
Validation: tests.test_rename_repos, tests.test_agent_skills; dry run in `<storage>/indemma/dryrun-1201.txt`
Next action: in the FEAT.448 freeze, runbook step 3 with `--skills`
Blockers / unverified: waits on the clean-up and the FEAT.448 freeze

## Refresh 2026-12-22

Done in fact: every skill folder on main is named indemma-*. The wait for the FEAT.448 freeze (renaming the repositories) is over. Open: an independent review and the named check (tests/test_agent_skills.py).
