# Canonical task backlog

Current priorities are in [TODO](../../../TODO.md); the three stable queues are
`mapedits/`, `fixes/` and `features/` (their `README.md` views are written by `rebuild` and not committed).
Status changes do not move a record's path. The records are the only committed source: `TODO.md` is the one
committed derivative, rebuilt after every merge.

## How to work

1. Read the assigned task, relevant [contract](../../contracts/README.md) and
   [decision](../../decisions/current-project-decisions.md), not the whole archive.
2. Edit the task's metadata and remaining scope. Its frontmatter is JSON scalar
   values in a simple YAML-shaped header; no provider-specific service is needed.
3. `python3 tools/task_index.py rebuild` writes `TODO.md` and the ignored category views; a branch need not
   commit `TODO.md` (`land.sh` rebuilds it after the merge, so it never conflicts). `check` finds a
   record that breaks a rule (a former ID that is a live ID, a body `Status:` line, an owner on a finished record;
   `--strict` for every record, otherwise those changed against origin/main). `list --kind=mapedit --priority=P1`
   filters without loading scopes; `find TEXT` searches IDs, former IDs, titles and bodies; `show MAPEDIT.28`
   reads one record; `set ID STATUS` changes the status and clears the owner of a finished one.
4. Record validation, branch/SHA, next action and omissions in the same task.
   An implemented but unseen place remains `needs-verification`, not silently done.

Small compatible map edits share one owner/worktree and context setup. File each
with the request, stable room keys and expected result, then process a bounded batch
under [the batch workflow](../../agent-workflow.md#small-map-edits-in-batches).
Plan/apply together, run the deduplicated union of focused checks and one quick gate,
refresh found inputs once through the designated writer if needed, and hand off/land
once with grouped IDs. Keep each ticket's provenance, undo, status and visual result;
shared evidence links avoid repeated test reports. Split complex/conflicting edits,
new heuristics/contracts or rebakes. No fixed batch size and no wait to fill a batch.

The client also files lightweight requests with `mrequest DESCRIPTION`, capturing
selected/viewed/current room context and sending it to the project's Worker. Processors use
`python3 tools/finds.py review` and `accept ID,ID --write` from a checkout with main's tickets
to create tickets once per request identity, then process them in batches.
See [client filing and intake](../../mapedit-requests.md) for locations and retries.

Create new requests with `python3 tools/task_index.py new --kind=mapedit
--title="<place and requested change>"` (also `fix` or `feature`). It reserves the
next MAPEDIT/FIX/FEAT number through origin, from any branch or machine: one push of
`refs/tickets/<ID>` that fails if the ref exists, after which `new` takes the next number. Two branches
that each file a record never share an ID and never conflict. Offline, `new` refuses; with `--provisional` it
files `FIX.p-<slug>`, and `task_index.py assign FIX.p-<slug>` (online) renames the record and rewrites the ID in
the branch's changed text before landing; `land.sh` refuses a provisional ID. A former ID goes in the
frontmatter list `renamed_from`, never reused as a live ID. `load()` still stops on a duplicate ID.

## Migration evidence (2026-10-12)

The exact [live TODO snapshot](../../history/todo-before-2026-10-12.md), including
34 previously uncommitted lines, and old changelog (archive: history/changelog-through-2026-10-11.md (git tag docs-archive-2026-10-21))
are retained unchanged. Source SHA-256:

- TODO: `36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8`
- Changelog: `8b6e5d0b25614eca020fb598a21629ec28b45e5c80891cbeb0627cf8ef740552`

Every extracted numbered/unnumbered task scope has its source lines/hash and dated
content in a record. Historical startup rules, owners, pauses and already-exists
context remain in the archive; standing constraints are in decisions/contracts.
The one-time importer is `tools/migrate_tasks.py`; it refuses to overwrite a
maintained backlog. Daily work uses task_index, not another migration run.

225 initial per-ID semantic triages, plus reconciled decision lists, are preserved
in [triage evidence](../archive/project-setup/triage-evidence.json). Priorities follow the
user's geometry/presentation focus. Uncertain older work remains `needs-review`;
no migration claim establishes fresh runtime health of every item.

ID reconciliation:

- `R.3`: ground unification; distinct outdoor ledges become `R.3-ledge`.
- `9.12`: HUD; distinct menu review becomes `9.12-menu`.
- Overlapping `FEAT.5` source chunks merge into one record.
- `7.12` and `9.7` parked pointers merge with their full parked scopes.
- Unnumbered requests keep deterministic `LEGACY-...` IDs. New work uses numbered
  MAPEDIT/FIX/FEAT IDs, not another legacy ID.

Done/superseded records remain in category indexes as evidence. Old question lists
have current triage banners so an answered choice does not become a new user blocker.
