---
id: "FIX.1115"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1115 — World smokes leak the session (SessionController and its peers) at exit when a test ends soon after play
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Found 2026-12-12 (pkg29 reds round, FIX.1100-1107)

Gate runs end with "21 ObjectDB instances were leaked at exit" and "9 resources still in use": the session's objects
(SessionController, CommandSink, ActionModel, ActionFacts, FriendRules, MapMatch, MapeditRequest with its ErrorRing and
Mutex, HeldNodes). The same 21/9 on main's own gate <storage>/tmp/indemma-gate-2266057 in placement_contract_smoke and
town_sides_smoke (limit 50 there), and in first_person_smoke on branch gates (limit 10 in tests/leaks.txt: LEAK 21>10).
Intermittent: a direct run of first_person_smoke shows none; a 4 s wait before end_test removes it. A probe that frees
the explorer by hand finds SessionController still alive 8 s later (refs 3), with FriendRules.changed/marked and
ActionModel.reported connected to it; the probe's own test script may be one holder. Limit not raised.

