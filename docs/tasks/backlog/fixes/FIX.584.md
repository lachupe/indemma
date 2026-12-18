---
id: "FIX.584"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.584 — A dark smear along the Greenway just north of Bree 117098

## Goal and scope

Found by the coordinator's distance-dial check, 2026-11-20: a blurry dark streak along the road north of 117098, and a
near-black pond to its west; smoke, a ground patch or a dark paint. Pictures on arch: the sibling storage/check294/woods/117098-z170.png,
the sibling storage/check294/sides/117098-shoulder.png, storage/check294/woods/117098-low.png.

## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation
Named checks: a new test: test_no_dark_ground_smear.py (to be written by the fix: no ground patch or paint along a road is darker than the land beside it by more than a set margin).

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

## Capture

Capture rooms: 117098
Look from the south at the road north of Bree.
## State note (2026-12-17, old bugs batch 9)

Still open, unjudged: the filing pictures (storage/check294) are gone and no later picture of 117098 at that zoom was found.
Picture wanted: 117098 at zoom 170 looking north along the Greenway, and its shoulder view, on today's main; compare with
FIX.586's specks (the same area) before deciding whether it is a cause of its own.
