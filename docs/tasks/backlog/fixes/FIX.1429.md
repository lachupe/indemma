---
id: "FIX.1429"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1429 — Check whether a wiki or MumeDB importer sends a personal email address as its client name
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Finding 2026-12-22 (read only, nothing run)

Found by the session "Wrapping up", which reports that it asked the user "May a session read the wiki and MumeDB importer scripts for FIX.1429?" and that the user answered on 2026-12-22: "Yes, read only". It read them on origin/main. Entered here by the FEAT.718 session, which did not read the importers itself. - `tools/import_item_stats.py` line 61 (the wiki importer) puts the project's personal email address into `USER_AGENT`, and `fetch_wiki()` sends it to docs.mume.org for the pages Armour and Weapon. It goes out only with `--wiki` when a page is not in the cache, or with `--refresh`. - `tools/import_mumedb.py` names no address and no person. `tools/import_mobs.py`, `tools/finds.py` and `tools/release/publish.py` are clean too. - Fix proposed, not made: a generic client name without an address, as in `tools/import_mobs.py`. It waits on the user's answer. - Until then do not run `import_item_stats.py --wiki`: neither machine has its default cache folder, so it would send the address.
