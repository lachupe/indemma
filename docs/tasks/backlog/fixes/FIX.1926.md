---
id: "FIX.1926"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"measurement": "27 of 27 ice rooms take the ice tint, no other cave changes"}
topic_plan: "self"
fast_check: "rule test of the cure"
deep_check: "landing gate and a picture"
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
stage: "in-progress"
branch: "fix/ice-and-sky-1227"
worktree: "mume3d"
assignment: {"session": "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/ice-and-sky-1227", "started": "2026-12-27T08:28:49Z"}
---

# FIX.1926 — Ice caves are drawn as brown rock (8608 Icy Cave)
## Goal and scope

Outcome: an ice cave reads as ice, not as brown rock.
Constraints: cured at the cause for every place it affects; no room list.

## Acceptance

- 8608 Icy Cave: walls, roof and floor read as ice in the game's muted colours.
- All 27 ice rooms take the ice's own tint, none another rock's; every other cave is unchanged.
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

## Cause (study of 2026-12-26)

The ice look is chosen but takes the brown rock of its frame (STONE_OWN 0 for ice in cave_shell_top.gdshader), its blue is capped (tone.py TINT_MOST) and ochre streaks lie over it (surface.py). 12 of 27 ice rooms wear another rock's tint. Study: storage/topics/goblin-shape/round-1226/41-picture-faults-REPORT.md (arch), pictures shots/nb1226.
