---
id: "FIX.1599"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "17 orphaned map edits from Mapedits"
verification: {"visual": "the bones at 17755 thin out when zooming out"}
topic_plan: "self"
fast_check: "prop_amounts_smoke"
deep_check: "pictures after the bake"
review: {"reviewer": "Fresh Opus review of orphan batch", "model": "opus", "day": "2026-12-27", "sha": "9b8c5f559c", "verdict": "land", "check": ["prop_amounts_smoke"], "remaining": "The bones at 17755 seen thinning out after the bake.", "source": "Opus re-review at 9b8c5f559c, 2026-12-27", "topic": {}, "recorded_by": "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e"}
implementers: ["17 orphaned map edits from Mapedits", "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit orphans", "Mapedits"]
stage: "handed-over"
branch: "claude/mapedit-orphans-1227-abd506@ba7ff617707a34f188d30e357562076b5b1240c7"
worktree: "mapedit-orphans-1227-abd506"
assignment: {"session": "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "name": "17 orphaned map edits from Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mapedit-orphans-1227-abd506", "branch": "claude/mapedit-orphans-1227-abd506@ba7ff617707a34f188d30e357562076b5b1240c7", "started": "2026-12-27T01:59:22Z"}
---

# FIX.1599 — Hand prop lines cannot carry the amount word, so hand-placed bones never thin out on zooming
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A hand prop line can carry the amount word; the bones at 17755 thin out when zooming out.
- A hand line without the word stays counted as before.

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

## Scope

From MAPEDIT.1243 (skulls and bones do not react on zooming). OverlaySchema.PLACED_KEYS and valid_prop allow no amount on a hand prop line; the Lost Trail's two hand bones lines carry n=12 and are counted, never thinned. Wanted: hand lines take the amount word, then those two say many. FIX.754 did not cover hand lines.

## Views

Capture rooms: 17755

## Independent review 2026-12-27 · 9b8c5f559c · Fresh Opus review of orphan batch

- reviewer: Fresh Opus review of orphan batch
- model: opus
- day: 2026-12-27
- sha: 9b8c5f559c
- verdict: land
- check: prop_amounts_smoke
- remaining: The bones at 17755 seen thinning out after the bake.
- source: Opus re-review at 9b8c5f559c, 2026-12-27
- recorded_by: 5ca783d7-c4f8-40ba-9cc1-e11b40cb304e
