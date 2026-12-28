---
id: "FIX.1476"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No stepped hole with blue showing through in the ground south-west of the building at 103155"}
topic_plan: "self"
fast_check: "ground test for the cause"
deep_check: "game check at 103155 after landing and bake"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
landed: "def4d07af4d2 2026-12-25"
landed_work: "def4d07af4d2"
review: {"reviewer": "indemma-reviewer-1225", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "def4d07af4", "verdict": "land", "check": ["test_shell_rock.py"], "remaining": "bake side_pieces and cave_shell, then look at 103155 (and 8438, 5588) for a slot at the cap rim; tests not run", "source": "storage/verify-queue/review-repaired-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec", "landed": "def4d07af4d2 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1476 — A stepped hole in the ground (blue shows through) south-west of the building at 103155
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The ground south-west of the building at 103155 is whole: no stepped hole, no blue showing through.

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

## Note 2026-12-24

Branch fix/1476-ground-hole-1224 @ d35341bb1e (pushed, not landed). Cause: in the Last Bridge Fortress frame, storey 0, the one shell room 120210 (isolated tunnel) owned every point nearer to it than to any other room, unbounded (shell_rock): land kind SHELL and the surround's shell plane drew nothing SW of 103155, while the cave shell mesh stops 2.5 units round its rooms. Change: on a storey with a room under the open sky the rule ends at DRAWN_REACH (MASSIF_GROW+EDGE_OUT, now defined in shell_rock and read by cave_shell/field); shell_rock() takes rows, so frame_land.storey_rock and cave_shell surround_gives_way share it; underground storeys unchanged; facts frame.shell_rock and folders.json note updated; test added. Bake: steps that run once: side_pieces (frame_land), cave_shell. May change with reason: frame_land.bin kinds and shells planes on surface storeys, cave_shell closings beside them. Must stay equal: everything on underground-only storeys and all other outputs. UNRUN (task limits): tests, imports, gate, bake, screenshots, game look; no PLEASE LAND sent. Unverified: a hairline or up to about 1.5 unit slot at the cap's rim (massif wander, 4 unit surround faces); other surface-storey cave-shell frames change too (look at Goblin-town 8438 entrance, east of the fortress near 5588).

## Independent review 2026-12-25 · def4d07af4 · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: def4d07af4
- verdict: land
- check: test_shell_rock.py
- remaining: bake side_pieces and cave_shell, then look at 103155 (and 8438, 5588) for a slot at the cap rim; tests not run
- source: storage/verify-queue/review-repaired-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
