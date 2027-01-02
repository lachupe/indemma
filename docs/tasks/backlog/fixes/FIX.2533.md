---
id: "FIX.2533"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2533 — Fault list from the pictures of 2027-01-02: Fornost, Rivendell, Lorien, Tharbad, Havens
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

## Found 2027-01-02

About 25 places with room and picture, worst first: storage/topics/mapedit-handover-0102/FAULTS.md. Split it into tickets per cause when taken up.

## Lorien lines, 2027-01-02

Split into FIX.2536 (trunk at 22531), FIX.2537 (banks at 21959, 21966), FIX.2538 (stream at the rampart), FIX.2539 (platform at 22009/22010). The broken path edging at 21967 is under work on the same branch.

## 21967, 2027-01-02

The broken path edging at 21967 is the open, unclosed ends of the kerb runs of mirror-walk.glb. Commit b00b4bbf0e (in today's bake, integration/shared-bake-0102) closes every run of stones at its ends and joins the ring at its start; the walk was rebuilt with it. Nothing more to do than one picture of 21967 after that bake.

## Split 2027-01-02 (towns)

3915 roof: MAPEDIT.1861. 3855: FIX.2540. Sign and notice board in 3914: FIX.2541.

## Split 2027-01-02 (towns, second part)

Log in 3914: FIX.2543. 17857: FIX.2544. 3863: FIX.2545.

## Split 2027-01-02 (towns, third part)

3856: FIX.2544. Inlays at 108503, 104201, 3914: no fault in the code; the holes are the stones cut out on purpose as wear (tools/house_lab/inlay_stones.py), so less wear is a choice of look. 38148 north is for bugs-rock: the data asks for the kit_doorway frame, but none is seen; it is either not laid or buried in the cave shell (bake/side_pieces, side_draw.gd; not run). Up to 136 door edges.

## Split 2027-01-02 (rock)

34065 west: FIX.2551, pieces pressed flat were lit with wrong normals. 5110: FIX.2553, the face of the cave shell.
