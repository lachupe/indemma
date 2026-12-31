---
id: "FIX.2288"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
landed: "f4a2a0a8f251 2026-12-31"
user_word: {"quote": "Ok, close bugs in verify state.", "day": "2026-12-31", "source": "chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-31"
---

# FIX.2288 — A pilaster of the wall stands in the middle of an open doorway (111188)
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

## Seen

Picture storage/rented/results/fix-black-opening-1229-1229-102808-3380798/pics/eyes-111188.png (main plus the black panel fix, 12-29): the neighbour's cream pilaster hangs in front of the arch, its foot above the floor. Look again after the next house kit bake (Rivendell bays rebuilt there) before mending.

## Decisions and evidence

30 Dec, Bugfixing on a picture of main: 111188 north, the pilaster in the middle is gone; two bare orange posts stand free before the arch and two thin lines hang in the opening. Still open.

## Decisions and evidence

30 Dec 19:36, House kit: the fault a player sees is the cream block at the top of the arch: the foot of the Bakery's (7991) corner post, one storey up, over the middle of the opening (main's records). The two orange posts of the picture are 111188's own leaves swung toward the camera by the picture tool, not by the game. Tonight's bake does not cure the block. Decided by House kit: no corner post over the clear opening of a lower doorway, for the next bake; the picture tool swings leaves as the game does. Branch fix/2288-doorway-posts-1230. Two thin lines: unexplained.

## Decisions and evidence

30 Dec 20:18, correction: the orange posts are the room's own open leaves and by the code a player sees them too; they are FIX.2437. Branch fix/2288-doorway-posts-1230 @ 4b0ba3e222: no corner post over a lower doorway's clear opening (2 posts of 12651 go: 7991 over 111188, 105227 over 8053), for the bake after bake1230e.

## Note 2026-12-30

Ready for the bake after bake1230e: fix/2288-doorway-posts-1230 @ f4a2a0a8f2 (base 975cfdbe98). Review LAND with one medium finding, now mended: the doorway is placed by the gate's own geometry, hill flanks and void ways included. Counted on main's records: 12651 post pieces to 12649; gone are 7991 south (over 111188 north) and 105227 west (over 8053 north). 1121 related Python tests pass, five new. Before landing: merge main, quick_gate --landing. After the bake: a picture of both doorways.

## Closed by the user, 2026-12-31

> Ok, close bugs in verify state.

Source: chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
