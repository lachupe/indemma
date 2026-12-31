---
id: "FIX.2452"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "No opening beside a shut lid, open leaves at the opening"}
topic_plan: "self"
fast_check: "tests/shell_lid_smoke.gd"
deep_check: "pictures of 782 up and 105261 north"
stage: "in-progress"
branch: "fix/lid-covers-hole-1231"
worktree: "mume3d-bf-2368"
stage_note: "doors worker, follow-up"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2368", "branch": "fix/lid-covers-hole-1231", "started": "2026-12-31T00:31:16Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "8f3505739b", "verdict": "land", "check": ["shell_lid_smoke"], "source": "<storage>/topics/bugfixing-1230/review-339.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.2452 — A lid in a round hole in a cave roof covers only half of it (782 up), and the open stone leaves of 105261 north stand in front of the rock
## Goal and scope

Request: seen by us in the pictures of fix/doors-1230-new @ cbf9fa7e78, 31 Dec 2026 (doors-new-sheet-round2.jpg); not a player's report.
Outcome: a shut lid closes the whole opening it stands in, up and down, whatever the opening's outline; open leaves of a rock door stand at the opening, not out in front of the rock.
Depends on: FIX.2432 and FIX.2433 (fix/doors-1230-new).
Constraints: hidden ways stay hidden until found; a way whose record says leaf "none" gets no lid (MAPEDIT.1789). Client only, no bake.

## Acceptance

- Every shut lid up or down through cut rock covers its opening's outline; counted over the whole map before and after, 0 left.
- 782 up shows no black opening beside the shut lid.
- The open leaves of 105261 north, and of every rock door like it, stand within the opening's jambs.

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

## Note 2026-12-31

31 Dec: the lid part is on fix/lid-alone-1231 @ 8f3505739b (Refs only), gate passed, for the 13:00 bake because way_shape.gd is a bake input. Left: open leaves of 105261 north stand out before the rock (a smoke said 0 out, the picture says otherwise); 19 ways whose opening is shallower than the leaf need a deeper cut (bake); the ladder at 782 runs into the shut lid; the boulder at 8150 looks like a pale flat slab. Never land fix/lid-covers-hole-1231.

## Independent review 2026-12-31 · 8f3505739b · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 8f3505739b
- verdict: land
- check: shell_lid_smoke
- source: <storage>/topics/bugfixing-1230/review-339.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
