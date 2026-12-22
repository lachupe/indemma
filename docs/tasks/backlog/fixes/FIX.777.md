---
id: "FIX.777"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.777 — Cave ice is stretched and streaked, with hard seams across walls and floor (ABR glacier ice cave 119321)
## Goal and scope

The ice surface (FEAT.453 A, the cave_stones array's ice slice, ambientCG Ice001) draws stretched and streaked in the glacier ice
cave of the Ancient Broken Road (frame space:glacier-ice-cave, rooms 119319-119322): long smears along walls and floor, and hard faceted
seams where the triplanar projections meet or the shell's facets turn. Rock, earth and hewn rooms in the same pictures do not show it so
strongly. Owned: src/runtime/world/shaders/cave_shell_top.gdshader (stone_read, triplanar_weights, parallax on the dominant layer),
the ice slice's import, bake/cave_shell (ice rooms' facets).

## Acceptance

- The ice cave's walls and floor read as ice without smears or straight seams at play distance and in first person.
- Rock, earth and hewn rooms look as before.

## Validation

Off-screen pictures of the same views before and after, through the laptop (the picture machine).

## Decisions and evidence

Found in the Caves session's pictures of the landed FEAT.453 A+B1 (2026-12-01); the user has seen them.
Pictures of 290d80d17 (landed FEAT.453 A+B1): <storage>/caves/pictures-453-ab1/raw2/abr-ice-119321-trix.png, raw/abr-ice-119321-eyes.png, raw/abr-ice-119320-eyes.png.
Suspects, unverified: the triplanar blend sharpness on steep faceted normals; the parallax march on the ice picture (high-contrast height);
the ice's tile size (ROCK_TILE 13 m) against its picture; low triangle density of the ice rooms' shell.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: each cave surface takes its own share of the relief depth, bump and grain (cave_shell_top.gdshader STONE_RELIEF,
STONE_GRAIN), measured from its picture by tools/pack_cave_stone.py --measure: the land's rock's height step and light-and-dark spread
over the surface's own (ice: relief 0.34, grain 0.37; earth relief 0.62). Ice001's height is three times as steep as the rock's and
its grain 2.7 times as contrasty: the relief march stepped and smeared on it with the rock's depth.
Validation: shader_compile_smoke on Forward+ (xvfb); pictures of the ice cave before and after from the laptop.
Next action: the laptop's pictures of 119321/119320 on this branch; if the faceted seams stay, they are the shell's geometry (FIX.778's wall section)
Blockers / unverified: no picture yet

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-02; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: fix/cave-ice-stretch-777
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 119321.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: landed 2026-12-02 (fix/cave-ice-stretch-777); verifier shots pending; stage note says next verify
