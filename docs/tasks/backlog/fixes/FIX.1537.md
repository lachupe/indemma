---
id: "FIX.1537"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Fix 1537 and 1131 white ball, drips"
requests: ["229bb89084b6efee1cd65b11607e4f56"]
verification: {"scenario": "A house, hut or tower icon that is seen through shows no porch glow, and shows it again when solid"}
topic_plan: "self"
fast_check: "tests/portal_icons_smoke.gd"
deep_check: "none: the rule test covers every icon kind with a porch lantern"
stage: "in-progress"
branch: "fix/1537-white-ball-1223"
worktree: "focused-wiles-d9230e"
assignment: {"session": "4e7c202e-c3e2-4c76-894c-5ab01f42c2c0", "name": "Fix 1537 and 1131 white ball, drips", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "focused-wiles-d9230e", "branch": "fix/1537-white-ball-1223", "started": "2026-12-23T16:32:46Z"}
implementers: ["4e7c202e-c3e2-4c76-894c-5ab01f42c2c0", "Fix 1537 and 1131 white ball, drips"]
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "opus", "day": "2026-12-23", "sha": "fbea63fa065c", "verdict": "land", "check": ["portal_icons_smoke"], "source": "subagent report 2026-12-23, session Fix 1537 and 1131 white ball, drips", "topic": {}, "recorded_by": "4e7c202e-c3e2-4c76-894c-5ab01f42c2c0"}
---

# FIX.1537 — A plain white ball hangs beside the player on Windblown Jetty (1732)
## Goal and scope

Request: the user in play, 2026-12-22: "what is this ball?#"
Outcome: no unexplained white ball stands or floats on the jetty.
Depends on: not analysed yet
Constraints: not analysed yet

Fact and owner: not analysed yet

## Acceptance

- no unexplained white ball stands or floats on the jetty.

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

## Request

The user in play, 2026-12-22, version 0.3.0, at Windblown Jetty (1732), verbatim: "what is this ball?#"

| Request | Room | Words | Picture |
| --- | --- | --- | --- |
| 229bb89084b6efee1cd65b11607e4f56 | 1732 | what is this ball?# | <keep>/finds/request-pictures/229bb89084b6efee1cd65b11607e4f56.webp |

Capture rooms: 1732

Done when: no unexplained white ball stands or floats on the jetty.

## Note 2026-12-23

2026-12-23 cause: the ball is the porch lantern's glow (PropLights LampGlow, a sphere of 8 sides) of the Grey Havens Lighthouse (1733), whose front is 1732's south side. PortalIcon.set_faded() makes the tower see-through for the camera, but the glow was no piece of the icon and stayed solid. The house kit's lanterns had the same fault, mended after 0.3.0 by 5e5f39ebe8. Fix on fix/1537-white-ball-1223: the icon hides its glows while faded. No bake.

## Independent review 2026-12-23 · fbea63fa065c · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: opus
- day: 2026-12-23
- sha: fbea63fa065c
- verdict: land
- check: portal_icons_smoke
- source: subagent report 2026-12-23, session Fix 1537 and 1131 white ball, drips
- recorded_by: 4e7c202e-c3e2-4c76-894c-5ab01f42c2c0

## Note 2026-12-23

2026-12-23 proof on the real map: at 1732 the icon of space:lighthouse (tower, Elven_Lighthouse.glb) holds a LampGlow 2.8 above the floor, 7.65 south of the room's centre, radius 0.11; with the fix it is hidden while the tower is faded. portal_icons_smoke fails for house, hut, tower and the Prancing Pony model without the fix, passes with it (78 checks). 189 building icons meet the rule for a porch glow. Not checked by picture.
