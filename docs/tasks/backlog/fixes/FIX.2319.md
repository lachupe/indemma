---
id: "FIX.2319"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Hardening"
closed: "2026-12-29"
superseded_by: "FIX.2195"
---

# FIX.2319 — Wrapped quiet info reply leaks I<hex> marker lines to Log when war fame has no number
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

## Live test 2026-12-29

Found in laptop live test 2026-12-29 (Idwar, feat/899-ux-phase2-1229 @ 8de3a7263d, board ba18de5198b0), USER REPORT: marker lines appear in the Log about once a minute. MUME wraps the marked quiet info reply at ~80 cols into 2 lines (I<hex>[ Fornost| unknown at war| ... | 66 / | 66 | 127 | 127 ]I<hex>); core passes both as Terminal.Output + Log.Line and fails Input.Reply with no reply. Root cause inspected in mume3d-libs/mumetext/src/mumetext/MarkedInfo.cpp:133: fame regex requires (-?\d[\d,]*) so "unknown at war" makes marked_info::parse() return {}, causing QuietCapture::readMarkedLine() (QuietCapture.cpp:292-320) to release both lines unmasked. Needs indemma-libs C++ fix extending FEAT.819 (also check wrap boundaries without |). Do not hack in GDScript.

## Superseded 2026-12-29 by FIX.2195

Duplicate of FIX.2195, which already fixed 'unknown at war' and token-based marked-info hiding in indemma-libs origin/main @ d2c5ab7 (merged 2026-12-29 12:01). Laptop live run used a pre-d2c5ab7 libmumecore_godot.so.
