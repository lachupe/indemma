# Canonical task backlog

Follow [refinement and closure](../../agents/issue-tracker.md), [task commands](../../manual/landing.md#task-records)
and [map-edit intake](../../mapedit-requests.md). Priorities follow [goals](../../plan/goals.md).
Keep records in `mapedits/`, `fixes/`, `features/` or `perf/` across status changes.
Each frontmatter value is JSON. The board reads records on origin/main. The landing rebuilds TODO and
the pipeline. Category READMEs are local generated views.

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
in [triage evidence](../archive/project-setup/triage-evidence.json). The original priorities reflected the October geometry work. Uncertain older work remains `needs-review`;
no migration claim establishes fresh runtime health of every item.

ID reconciliation:

- `R.3`: ground unification; distinct outdoor ledges become `R.3-ledge`.
- `9.12`: HUD; distinct menu review becomes `9.12-menu`.
- Overlapping `FEAT.5` source chunks merge into one record.
- `7.12` and `9.7` parked pointers merge with their full parked scopes.
- Unnumbered requests keep deterministic `LEGACY-...` IDs. New work uses numbered
  MAPEDIT/FIX/FEAT/PERF IDs, not another legacy ID.

Done/superseded records remain in category indexes as evidence. Old question lists
have current triage banners so an answered choice does not become a new user blocker.
