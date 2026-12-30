---
id: "FIX.2415"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Moria"
verification: {"scenario": "Under rock the floor 0, 3 and 7 body lengths away is lighter than before; houses, open sky and backdrop unchanged"}
topic_plan: "self"
fast_check: "lighting_smoke"
deep_check: "landing gate"
review: {"reviewer": "indemma-reviewer (fresh agent), lantern 1230", "day": "2026-12-30", "sha": "c76942b8fbfa", "verdict": "land", "check": ["lighting_smoke"], "source": "<storage>/durins-gate-1229/review-2415.md", "topic": {}, "recorded_by": "8d4accec-9c08-5e32-94ed-04f5d44ea98e"}
implementers: ["8d4accec-9c08-5e32-94ed-04f5d44ea98e", "Moria"]
stage: "handed-over"
branch: "fix/lantern-brighter-1230@c76942b8fbfa12c2801b0da28bd87537721670ea"
worktree: "mume3d-moria-gate-1229"
stage_note: "Gate and review green; pictures of the three strengths: <storage>/durins-gate-1229/lantern-three.png (no glare)"
assignment: {"session": "8d4accec-9c08-5e32-94ed-04f5d44ea98e", "name": "Moria", "machine": "archalpha", "worktree": "mume3d-moria-gate-1229", "branch": "fix/lantern-brighter-1230@c76942b8fbfa12c2801b0da28bd87537721670ea", "started": "2026-12-30T16:11:04Z"}
---

# FIX.2415 — The light the player carries under rock is one step brighter
## Goal and scope

Request, the user's words, 2026-12-30 (Moria session):

> Well, make the lantern light stronger or so, so that you see enough of it

> Propose different strength

> This us about game play after all!

Three steps were shown on paper (floor light about x1.6, x2.4 and x4 against that day's); the user answered:

> 1

Outcome: the light the player carries under rock goes from strength 1.8 with falloff 0.31 to 3.4 with falloff 0 (the second step), in every cave.
The user first answered "1", saw that step in the game beside the old light (`<storage>/durins-gate-1229/lantern-before-after.png`)
and decided on 2026-12-30:

> Land number 2

Houses, the open sky and the backdrop stay. No bake.
Depends on: none
Constraints: FIX.1379 (the pool is read from `CaveLight`), FIX.796 (the backdrop stays darker than the darkest rock).

Fact and owner: none; the values live in `src/runtime/render/cave_light.gd` only.

## Acceptance

- Under rock the floor 0, 3 and 7 body lengths from the figure is at least twice as light as with 1.8 / 0.31.
- Under a roof and under the open sky the carried light is unchanged; the backdrop stays darker than the darkest rock.
- A before and after picture of 101448 went to the user before the landing (done with step 1; step 2 follows from it by the words above).

## Validation

lighting_smoke

Capture lines:

```
lantern:101448:orbit:0:0.7:18
```

## Decisions and evidence

- The step: the user, 2026-12-30. Paper drawing: `<storage>/durins-gate-1229/gate-age/lantern.png`.
- Earlier requests: FIX.1379, MAPEDIT.1257.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-30

The user, 30 December: "Well, make the lantern light stronger or so, so that you see enough of it", "Propose different strength", "This us about game play after all!", and of three steps shown on paper (floor light about x1.6, x2.4, x4) he chose: "1". Strength 1.8 to 2.6, falloff 0.31 to 0.10, all caves; houses and open sky unchanged; no bake. Earlier requests: FIX.1379. One real game picture goes to him before it lands.

## Independent review 2026-12-30 · b4475d18b372 · indemma-reviewer (fresh agent), lantern 1230

- reviewer: indemma-reviewer (fresh agent), lantern 1230
- day: 2026-12-30
- sha: b4475d18b372
- verdict: land
- check: lighting_smoke
- remaining: lighting_smoke's own run on this tip; the before and after pictures of 101448 to the user
- source: <storage>/durins-gate-1229/review-2415.md
- recorded_by: 8d4accec-9c08-5e32-94ed-04f5d44ea98e

## Independent review 2026-12-30 · c76942b8fbfa · indemma-reviewer (fresh agent), lantern 1230

- reviewer: indemma-reviewer (fresh agent), lantern 1230
- day: 2026-12-30
- sha: c76942b8fbfa
- verdict: land
- check: lighting_smoke
- source: <storage>/durins-gate-1229/review-2415.md
- recorded_by: 8d4accec-9c08-5e32-94ed-04f5d44ea98e
