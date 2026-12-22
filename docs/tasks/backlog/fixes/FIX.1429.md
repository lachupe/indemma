---
id: "FIX.1429"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Scripts"
verification: {"test": "no script that names a User-Agent holds an email address"}
topic_plan: "self"
fast_check: "tests/test_tools_conventions.py"
deep_check: "none: one string changed, no other code reads it"
stage: "handed-over"
branch: "fix/1429-client-name-1222@ff8580cf45774c29ae2ae82d4bc576d3379f7602"
worktree: "fix-1429-client-name"
assignment: {"session": "72ac41ca-b99c-4a1e-ab1d-e227e0e85303", "name": "Scripts", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-1429-client-name", "branch": "fix/1429-client-name-1222@ff8580cf45774c29ae2ae82d4bc576d3379f7602", "started": "2026-12-22T08:36:26Z"}
implementers: ["72ac41ca-b99c-4a1e-ab1d-e227e0e85303", "Scripts", "Tools sweep laptop"]
review: {"reviewer": "fresh indemma-reviewer agent a7e034ce28f1ebe59", "model": "opus", "day": "2026-12-22", "sha": "ff8580cf4577", "verdict": "land", "check": ["test_tools_conventions.py"], "source": "side-session note FIX.1429-review-2026-12-22.md; its condition: gate green, and test_import_item_stats.py green in a separate run on the same commit", "topic": {}, "recorded_by": "72ac41ca-b99c-4a1e-ab1d-e227e0e85303"}
---

# FIX.1429 — Check whether a wiki or MumeDB importer sends a personal email address as its client name
## Goal and scope

Request: raised on 2026-12-22 by the tools sweep (FEAT.718), whose session could not read the importers because a privacy hook refused.
The user's words, 2026-12-22, as reported by the session "Wrapping up": to "May a session read the wiki and MumeDB importer scripts for
FIX.1429?" "Yes, read only"; to "Remove the email address from the wiki importer (FIX.1429)?" "Yes, fix it".
Outcome: no importer tells a server an email address or a person as its client name. `tools/import_item_stats.py` gets a neutral name.
Excluded: running an importer, fetching from the wiki, the Git identity lines of the landing scripts, and rewriting history.
Constraints: AGENTS.md principle 1 (remove the class of bug: a check forbids it in every tool).

Fact and owner: none (tooling, decides no game fact)

## Acceptance

- `tools/import_item_stats.py` names its client without an email address or a person.
- A check fails when any script under `tools/` or `bake/` that names a User-Agent holds an email address; it is red on the old line.
- The importer reads and writes the same as before.

## Validation

`tests/test_tools_conventions.py`, `tests/test_import_item_stats.py`

## Decisions and evidence

- The address stays in the repository's history. Rewriting history is not part of this ticket.
- The importer was not run and nothing was fetched from the wiki.

## Handoff / resume

Updated: 2026-12-22
Implemented: branch `fix/1429-client-name-1222`
Commit: ff8580cf45
Validation: on the test machine at ff8580cf45: test_tools_conventions.py (17) and test_import_item_stats.py (13) OK; the first is red with the
old line restored. Landing gate passed in 56 s, 14 Python modules with test_tools_conventions.py; test_import_item_stats.py is not in
its list and was run by itself.
Next action: the coordinator lands it
Blockers / unverified: importer not run. The guard misses an address built from parts, read from config or imported, and code outside tools/ and bake/.

## Finding 2026-12-22 (read only, nothing run)

Found by the session "Wrapping up", which reports that it asked the user "May a session read the wiki and MumeDB importer scripts for FIX.1429?" and that the user answered on 2026-12-22: "Yes, read only". It read them on origin/main. Entered here by the FEAT.718 session, which did not read the importers itself. - `tools/import_item_stats.py` line 61 (the wiki importer) puts the project's personal email address into `USER_AGENT`, and `fetch_wiki()` sends it to docs.mume.org for the pages Armour and Weapon. It goes out only with `--wiki` when a page is not in the cache, or with `--refresh`. - `tools/import_mumedb.py` names no address and no person. `tools/import_mobs.py`, `tools/finds.py` and `tools/release/publish.py` are clean too. - Fix proposed, not made: a generic client name without an address, as in `tools/import_mobs.py`. It waits on the user's answer. - Until then do not run `import_item_stats.py --wiki`: neither machine has its default cache folder, so it would send the address.

## Independent review 2026-12-22 · ff8580cf4577 · fresh indemma-reviewer agent a7e034ce28f1ebe59

- reviewer: fresh indemma-reviewer agent a7e034ce28f1ebe59
- model: opus
- day: 2026-12-22
- sha: ff8580cf4577
- verdict: land
- check: test_tools_conventions.py
- source: side-session note FIX.1429-review-2026-12-22.md; its condition: gate green, and test_import_item_stats.py green in a separate run on the same commit
- recorded_by: 72ac41ca-b99c-4a1e-ab1d-e227e0e85303

## Note 2026-12-22

Paused 2026-12-22 about 17:25 on the user's word, relayed by the session Wrapping up, which watches the board and wakes this session for a fault. State: ff8580cf45 is with the coordinator (message 5cc79a281215), review LAND recorded, not on main yet. After the pause: check that the ticket closes, remove the worktrees fix-1429-client-name (laptop) and mume3d-fix1429 (test machine).
