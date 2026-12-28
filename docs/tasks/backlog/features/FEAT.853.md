---
id: "FEAT.853"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A confirmed increase shows +X xp once and fades without shifting or covering controls. Login, reconnect, character changes, repeated snapshots, TP alone and losses produce no gain."}
topic_plan: "FEAT.852"
fast_check: "Replay the acceptance example"
deep_check: "Check reconnects, missing events and character changes"
---

# FEAT.853 — Show the latest XP gain below the XP and TP bars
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

## Player statistics track

Independent HUD proposal. Read CharVitals through the existing session path. Combine positive deltas within 500 ms, then replace the last label for a new burst. Hold two seconds and fade over three. Use the actual XP delta without inferring a kill. No new commands, storage or protocol layer. Check narrow layouts, open stat peek and held inputs. Deferred under FEAT.852. User proposal “Shall we may be add showing latest xp gain in the stat panel right below xp and tp panel? Small number +X xp and slowly fading away? Using their trick”
