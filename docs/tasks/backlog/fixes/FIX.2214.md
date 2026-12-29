---
id: "FIX.2214"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Hardening"
track: "Hardening"
verification: {"scenario": "The unchanged-rooms check gives no word where a model or picture changed or an earlier landing brought the cure, and still sends a true failure back"}
topic_plan: "self"
fast_check: "test_room_changes"
deep_check: "landing gate"
requests: []
dropped_requests: ["MAPEDIT.1572", "MAPEDIT.1573"]
stage: "baking"
branch: "fix/2230-test-git-env-1229@c633a4114d92155707552b2fdec705ee763f0361"
worktree: "mume3d-h2230"
stage_note: "package nb15"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "Hardening", "machine": "archalpha", "worktree": "mume3d-h2230", "branch": "fix/2230-test-git-env-1229@c633a4114d92155707552b2fdec705ee763f0361", "started": "2026-12-29T02:29:54Z"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening"]
review: {"reviewer": "indemma-reviewer (fresh agent), landing repair", "day": "2026-12-29", "sha": "7a9d403399ce", "verdict": "land", "check": ["test_room_changes.py", "test_hand_layers.py"], "source": "<storage>/tmp/hardening/review-2214b.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
---

# FIX.2214 — The check for unchanged rooms reopens cured tickets: it does not see a changed model, texture or neighbour, nor a cure that landed one package earlier
## Goal and scope

After a package, tools/room_changes.py says "its rooms printed the same before and after" and the ticket is opened again. By reading (28 Dec, storage/topics/bugfixing-1224b/1572-1574-findings.md) this is wrong in three cases:
1. The cure had landed one package earlier, so the base already held it: MAPEDIT.1573 and 1574 (in nb4-1228, 6bd69ee953; judged against nb5-1228).
2. A model or texture changed under the same file name: tools/room_fingerprint.gd prints the path, not the content.
3. The change stands in a neighbouring cell: MAPEDIT.1572, room 9545, whose Ingrove is a landmark next door.
30 tickets carry the note, six of them from 28 Dec (also FIX.1734, 1994, 2034; that these have the same cause is a guess).

## Acceptance

- A ticket whose cure is already in the base gets no word instead of a failure.
- A changed model or texture under the same name counts as a change; so does a changed landmark beside the room. Or the check gives no word for such a cure.
- A ticket that truly changed nothing is still sent back.
- The 30 tickets are listed with which of them were reopened wrongly; none is closed by the tool alone.

## Validation

A Python test for each of the three cases and for the true failure, red before the cure.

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

## Note 2026-12-29

The tickets carrying the note, judged again by the new rule (base not kept: the package's plan file is gone): - BAKE.184 2026-12-27 e741f3eda2f3 open reopened rightly by this rule - FIX.1000 2026-12-20 25fad6c0857a done base not kept: no word - FIX.1131 2026-12-22 89cca6448a11 done base not kept: no word - FIX.1233 2026-12-25 103a4ca85370 done an earlier landing already brought its work into the base - FIX.1266 2026-12-22 efd2add3708f done base not kept: no word - FIX.1268 2026-12-22 efd2add3708f done base not kept: no word - FIX.1353 2026-12-22 89cca6448a11 done base not kept: no word - FIX.1355 2026-12-22 89cca6448a11 done base not kept: no word - FIX.1377 2026-12-22 efd2add3708f done base not kept: no word - FIX.1378 2026-12-22 efd2add3708f done base not kept: no word - FIX.1379 2026-12-22 efd2add3708f done base not kept: no word - FIX.1436 2026-12-23 5e8290b9a6e2 done base not kept: no word - FIX.1502 2026-12-23 4b3e58667068 done base not kept: no word - FIX.1574 2026-12-24 b0bf5cc58907 done its work changes a model or a picture, which a room's print names without reading - FIX.1575 2026-12-24 b0bf5cc58907 done its work changes a model or a picture, which a room's print names without reading - FIX.1734 2026-12-28 6bd69ee95379 open an earlier landing already brought its work into the base - FIX.1918 2026-12-27 e741f3eda2f3 open reopened rightly by this rule - FIX.1994 2026-12-28 a3dc2e22eecb open its work changes a model or a picture, which a room's print names without reading - FIX.2034 2026-12-28 a3dc2e22eecb open an earlier landing already brought its work into the base - FIX.2139 2026-12-29 00cbffb4b0b4 open reopened rightly by this rule - MAPEDIT.1023 2026-12-22 89cca6448a11 done base not kept: no word - MAPEDIT.1472 2026-12-21 369596246582 done base not kept: no word - MAPEDIT.1495 2026-12-22 89cca6448a11 done base not kept: no word - MAPEDIT.1497 2026-12-22 89cca6448a11 done base not kept: no word - MAPEDIT.1500 2026-12-22 89cca6448a11 done base not kept: no word - MAPEDIT.1572 2026-12-28 a3dc2e22eecb done its work changes a model or a picture, which a room's print names without reading - MAPEDIT.1573 2026-12-28 a3dc2e22eecb done its work changes a model or a picture, which a room's print names without reading - MAPEDIT.1574 2026-12-28 a3dc2e22eecb done its work changes a model or a picture, which a room's print names without reading - MAPEDIT.1575 2026-12-29 00cbffb4b0b4 open reopened rightly by this rule - MAPEDIT.206 2026-12-22 89cca6448a11 done base not kept: no word - PERF.18 2026-12-23 76c289aa2671 done base not kept: no word - PERF.185 2026-12-23 5e8290b9a6e2 done base not kept: no word

## Independent review 2026-12-29 · 7c63b91bb997 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- day: 2026-12-29
- sha: 7c63b91bb997
- verdict: land
- check: test_room_changes.py
- source: storage/tmp/hardening/review-2230-2214.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 892d3373f213 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- day: 2026-12-29
- sha: 892d3373f213
- verdict: land
- check: test_room_changes.py
- source: storage/tmp/hardening/review-2230-2214.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Request link 2026-12-29

only quoted as an example of a wrongly reopened ticket (requests none. dropped MAPEDIT.1572, which held camera in room 9545 at 7565:83.68:695.16:0:45.8)

## Request link 2026-12-29

only quoted as an example of a wrongly reopened ticket (requests none. dropped MAPEDIT.1573, which held camera in room 9548 at 7808:1.55:480:21.3:1.1)

## Independent review 2026-12-29 · 7a9d403399ce · indemma-reviewer (fresh agent), landing repair

- reviewer: indemma-reviewer (fresh agent), landing repair
- day: 2026-12-29
- sha: 7a9d403399ce
- verdict: land
- check: test_room_changes.py, test_hand_layers.py
- source: <storage>/tmp/hardening/review-2214b.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
