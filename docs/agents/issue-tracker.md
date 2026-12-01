# Issue tracker: repo task records

Issues live as canonical Markdown task records in `docs/tasks/backlog/{features,fixes,mapedits}/`,
one file per ID (FIX.n, MAPEDIT.n, FEAT.n, legacy IDs). `TODO.md` (committed) and the category READMEs (ignored)
are generated from them: never edit those, and never open a second queue (GitHub Issues, `.scratch/`).

## When a skill says "publish to the issue tracker"

- Check first that no record already covers it: `python3 tools/task_index.py find WORD` (IDs, former IDs, titles
  and bodies; `list --title=WORD` filters titles only).
  Extend an existing record rather than duplicate it, and keep its ID.
- Create with `python3 tools/task_index.py new --kind=fix|mapedit|feature --title="..."`
  (add `--priority`), then fill in Goal/scope, Acceptance and Validation (see `docs/tasks/TEMPLATE.md`).
  Map-edit requests follow `docs/tasks/MAPEDIT-TEMPLATE.md` and `docs/mapedit-requests.md`.
- A spec or a multi-ticket effort gets a folder `docs/tasks/<effort>/` (`spec.md`, evidence); each
  implementable piece is still its own backlog record that links back to the folder.
  `new` reserves the number through origin (offline: `--provisional`, then `assign`).
- Finish with `python3 tools/task_index.py rebuild` and `check`.

## When a skill says "fetch the relevant ticket"

`python3 tools/task_index.py show ID`, or read the path given.

## Triage state

The frontmatter `status:` (open, needs-review, needs-decision, needs-verification, blocked, parked,
done, superseded) and `priority:` (P0-P3); `owner:` names the branch/session working on it.
Comments and conversation go under a dated heading in the record's Handoff section.
Checks waiting for the user's eye (needs-verification) are task records: `tools/task_index.py list --status=needs-verification` ([testing and tools](../current/testing-and-tools.md#visual-checks)).

## Wayfinding operations

- **Map**: `docs/tasks/<effort>/map.md` (Notes / Decisions so far / Fog).
- **Child ticket**: a backlog record made with `task_index.py new`, listed in the map; its body
  carries a `Type:` line (research/prototype/grilling/task) and `Depends on: IDs`.
- **Claim**: set `owner:` and `status: open`; **resolve**: add the answer under `## Answer`,
  set `status: done`, rebuild, and add a pointer to the map's Decisions so far.
- **Frontier**: the map's children that are open, unowned and whose dependencies are done.
