---
id: "FIX.2176"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "100528 from above: no sky colour round the rock and no flat square tiles; the look out through the opening unchanged"}
worker_size: "medium"
topic_plan: "self"
fast_check: "a rule smoke for the raised camera's background, to be written"
deep_check: "pictures of 100528 from above and looking out"
requests: ["FIX.1909"]
track: "Bugfixing"
---

# FIX.2176 — A cave with a way out stands in sky blue and on flat square tiles when seen from above (100528)
## Goal and scope

Request: the user, 2026-12-28, on a picture of 100528 from above: "Whats up with all the blue around it?", then "yes, improve terrain. Also squares are not so nice".
Reported room: 100528
Outcome: seen from the raised camera, a cave with a way out has no sky colour round its rock, and the land outside does not lie there as flat, hard-edged squares.
Constraints: the look out through the way stays ("Simple view / Keep today's sky and flat plain at the exits, only with the right light and weather").

## Acceptance

- 100528 from above shows no sky blue round the rock, by day and at night.
- No flat hard-edged square of land shows round it from above.
- In first person the view out of the way is the same as before.
- A cave without a way out looks the same as before.

## Validation

- A smoke red before the cure; the landing gate; pictures of 100528 and two other caves, before and after.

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

## Decisions and evidence

Split from FIX.1909, whose branch is already handed over for landing. The user, on a picture of 100528 from above: 'Whats up with all the blue around it?'. Asked whether the blue round caves should go away seen from above (recommended: yes), the user, 2026-12-28: 'yes, improve terrain. Also squares are not so nice'. Read as: no sky colour round the rock from the raised camera; the land outside a way must not lie there as flat, hard-edged squares, but read as terrain or not be seen from above; the look out through the opening stays. Cause: the sky is one background for the whole room (MapLighting.target(), way_out). Earlier choice that still holds for the look out: 'Simple view / Keep today's sky and flat plain at the exits, only with the right light and weather'. Picture on arch: storage/rented/results/mapedit-1132-1227-1228-074907-3181020/pics/passage.png. No code yet. Build it on fix/1938-hidden-cave-ways-1228 or after that has landed; whether it needs a bake is not known.
