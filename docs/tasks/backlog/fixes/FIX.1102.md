---
id: "FIX.1102"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1102 — Ring 0 land off its height in 3.1% of cut quads after pkg29 (worst 2.44 at 3762,1191)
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

## Found 2026-12-12 (release map tier on main ca67ec5aba, pkg29; blocks v0.2.0 by the user's hold)

    ERROR: FAIL: ring 0's drawn land is at() in the cut quads within 0.1 but for 3.1% (191 of 6139 off, worst 2.44 at (3762.451, 1191.04))
    ERROR: FAIL: ring 0's drawn land is at() in the cut quads within 0.1 but for 3.1% (191 of 6139 off, worst 2.44 at (3762.451, 1191.04))

Log: <storage>/tmp/indemma-gate-2266057/main-map/float_smoke.log. pkg29's landing gate did not run this test.
