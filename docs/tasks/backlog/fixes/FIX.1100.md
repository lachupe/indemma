---
id: "FIX.1100"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1100 — Hand-placed rooms moved off their hand spots in pkg29's layout (11636 by 0.06, 37921 by 0.25)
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

    ERROR: FAIL: Chamber of the Master Assassin (11636): the hand put it at [230.0, -189.0, 2.0] in space:the-dungeons-of-tharbad, the layout has (229.9375, -189.0) storey 2
    ERROR: FAIL: A Long Corridor (37921): the hand put it at [105.5, -205.75, -6.0] in space:moria, the layout has (105.5, -205.5) storey -6
    ERROR: FAIL: In a Cramped Antechamber (74858): the hand put it at [229.0, -189.0, 2.0] in space:the-dungeons-of-tharbad, the layout has (229.125, -189.0) storey 2
    ERROR: FAIL: Dark Hallway (5622): the hand put it at [330.0, -68.0, 0.0] in space:the-last-bridge-fortress, the layout has (330.0, -68.0625) storey 0

Log: <storage>/tmp/indemma-gate-2266057/main-map/hand_edits_hold_smoke.log. pkg29's landing gate did not run this test.
