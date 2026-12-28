---
id: "FIX.1939"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"measurement": "the five sides stand at or over their water or are named"}
topic_plan: "self"
fast_check: "rule test of the cure"
deep_check: "landing gate and a picture"
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
stage: "in-progress"
branch: "fix/river-land-1227"
worktree: "mume3d"
assignment: {"session": "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/river-land-1227", "started": "2026-12-27T08:29:13Z"}
---

# FIX.1939 — Land beside water is dug under its level after the surface stage (8197 S, 8196 S, 8554 N, 14635 W, 14721 W)
## Goal and scope

Request: split out of FIX.1890 on the lead session's word, 2026-12-26.
Outcome: land beside water that is at or over its level after the surface stage is not dug under it by a later stage.
Depends on: none
Constraints: ADR 0033 (drop rivers, not raise banks).

Fact and owner: not known until the digging function is named.

## Acceptance

- The function that digs each of the five sides (8197 S, 8196 S, 8554 N, 14635 W, 14721 W) is named from the dumps.
- Each side stands at or over its water in the next bake, or the words say why not.
- A rule test is red before and green after.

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

## Found while doing FIX.1890, 2026-12-26 (kept bake 20261226-023043, read only)

Land that is at or over the water after the surface stage ends below it in the final grid. | side | level | after fine stamp | after surface | final | |---|---|---|---|---| | 8197 south (deepest point) | 113.4 | 123.4 | 121.1 | 99.6 | | 8196 south (deepest point) | 110.7 | 123.6 | 121.2 | 97.7 | | 8554 north (low points at the edge) | 71.25 | 69.91 | 73.75 | 70.75 | | 14635 west | 38.66 | 38.94 | 38.69 | 36.81 | | 14721 west | 23.34 | 24.38 | 24.71 | 22.66 | Stamp and surface values come from the piece store's kept states, which may be from a later run than the kept bake. Ruled out: bank_floor() (it reaches 8196 and 8197); word_cliffs for 8197 (its report: side skipped, a walk or water beyond); a lower room in the dug ground (none). At the edge points: not a water middle disc, the channel line, a dry room's rect, an open way or a stand box. Not established: which planes function digs. The kept states do not hold the land between them. First step: run the next real bake with world_bake.py --snapshots. It keeps the land after fit, heights, fine_field, write and planes, and at the probes planes.beds, planes.pits, planes.banks and planes.mouths (bake/shared/snapshots.py). Read these points in each; add probes if the step between two is still too wide.

## Note 2026-12-27

2026-12-27: no kept run holds the land between the planes passes (20261226-154743 and 20261227-033354 keep step outputs only). Asked Bake maintenance for a --snapshots bake (board 0b0cc3bec7a5).

## Note 2026-12-27

2026-12-27: the read-out is ready (laptop bugfix-1226/1939-read.py and 1939-readout.md): run.json and height.npz of every probe plus that bake's world. On the current main world: 8197 S 15 low points (worst 13.88), 8196 S 18 (12.31), 8554 N 17 (0.50), 14635 W 23 (5.06), 14721 W none.

## Decision

2026-12-27, the user: "Yes, run it" to one test run of bake step 5 with --snapshots on the rented machine, after the second bake (nb3) has landed.

## Decision

2026-12-27, the user: "No, keep waiting" to running the one step 5 test on arch after nb3. It stays approved for the rented machine only, which has no way to run a bake step yet; no run on arch.

## Note 2026-12-28

On hold: needs one run of bake step 5 with --snapshots, approved once and on the rented machine only; rented.sh cannot run a bake step yet. Do not ask the user again unless that changes. Read-out ready: 1939-read.py and 1939-readout.md. No code, no branch left. Notes: storage/bugfix-1226 on arch (HANDOVER-2026-12-28.md).
