---
id: "FIX.1892"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"test": "red before the cure, green after"}
topic_plan: "self"
fast_check: "rule test of the changed decision"
deep_check: "map test over the whole shell and landing gate"
implementers: ["5a37ae5c-e9ce-455b-ba0c-782d3949316e", "Bugfixing laptop"]
stage: "in-progress"
branch: "claude/fix-1892-1891-built-caves-722747"
worktree: "fix-1892-1891-built-caves-722747"
assignment: {"session": "5a37ae5c-e9ce-455b-ba0c-782d3949316e", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-1892-1891-built-caves-722747", "branch": "claude/fix-1892-1891-built-caves-722747", "started": "2026-12-26T13:01:29Z"}
---

# FIX.1892 — Five cave ways end in lit rock flush at the side: a built room far above or below shuts them by its footprint
## Goal and scope

Request: the lead session of the Bugfixing laptop round, 2026-12-26, from the FIX.1796 review; the user, 2026-12-26: "fix bugs AT ROOT CAUSE".
Outcome: in the cave shell a built room shuts a way only where it stands at the way's height.
Depends on: FIX.1796 (branch fix/bugfixing-laptop-1226b).
Constraints: docs/contracts/bake-rules.md; a built room's own floor and kit walls stay clear of rock and shell faces.

Fact and owner: cave shell field (`tools/facts.py who bake/cave_shell/field.py`); row added if the rule has none.

## Acceptance

- A built room whose floor and walls do not reach the cave's height puts no rock into the cave's hollow, over the whole map; counted before and after.
- The ways at 60218, 37391 and 116613 have their recess and end in the dark; 123176 and 123174 are established and end as their neighbour asks.
- No shell face stands inside a built room that does stand at the cave's height.
- The map test no longer passes a blind way because a footprint lies across it unless that room stands at the way's height.

## Validation

Tests: `test_cave_shell_shipped.py` (map), `test_cave_shell.py` (rule). Red before, green after. Landing gate on the rented machine. Pictures of the five rooms only after a 7k bake.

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

## Note 2026-12-26

Left over from FIX.1796 (review 2026-12-26 assumes this ticket). At 60218, 37391, 116613, 123176 and 123174 a built room's footprint lies across the way, so cut_into() at its end (bake/cave_shell/field.py) makes the footprint rock and the wall stands flush at the side, with no end to darken. At 60218, 37391 and 116613 that room is 4.6 to 15.3 away in height, so it should not shut the way; 123176 and 123174: establish what stands there. Wanted: a built room shuts a way only where it stands at the way's height; count over the whole map, before and after; the map test in tests/test_cave_shell_shipped.py stops skipping these five. Details: storage/bugfix-1226/1796-review.md.
