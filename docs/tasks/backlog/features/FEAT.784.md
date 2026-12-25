---
id: "FEAT.784"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "last_teller_smoke: typing filters and selects names by freshness score (tell > narrate > same-side seen), Space confirms name and moves to message, Enter sends"}
worker_size: "medium"
fast_check: "tests/last_teller_smoke.gd"
deep_check: "tests/window_front_smoke.gd"
---

# FEAT.784 — Tell prompt: type-to-filter name selector with Space confirm and freshness-ranked session names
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

## User request 2026-12-25

User (2026-12-25): "I expect the following, i hit T, prompt appears where I can type. There is a name selector, when i just start typing, it quickly searches in the list of names. Best case, it noticed a name or remembered names from BEFORE and offers me based on freshness (we just spoke, someone just narrated. telling has greater score over narrates, we just saw same side person etc, or we know from before someone like that exists (skip last one for now, just current session). Soi type a few letters, each letter selects someone from the list, i press space -> this confirms selection and i can type my message, enter confirms and it goes out."
