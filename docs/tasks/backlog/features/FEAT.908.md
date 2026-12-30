---
id: "FEAT.908"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.908 — Effects that last stand as notifications in the lower right corner with a timer ticking up against the expected time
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

The user, 2026-12-30: "About the notification bar. For the notifications and things that stick as effect, we probably can add them as
notifications and keep in the right lower corner, with the visible timer ticking up vs expected time. Tooltip - name, more timings
explanations, including community timing values. This, as a ticket i guess for later." Not before the next release.
Now: icons under the portrait with a ring (MAPEDIT.1798 puts "on for" and "about left" in their tooltip). Known times:
data/ui/effect_timings.json (community values) and the learned clocks of src/runtime/session/spell_timers.gd. To settle first: whether
the icons under the portrait stay (the user, 2026-12-29, chose good effects only under the portrait "for now at least").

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
