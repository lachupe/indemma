---
status: current
checked: 2026-12-22
---
# Shaders: handover of the main session, 2026-12-22 09:15

For the session that continues on the laptop (the edit machine). The user, 2026-12-22: "Write a handover, we move the session to the
laptop". Plan: [shader-track.md](shader-track.md). First evidence: [shader-review-1221.md](shader-review-1221.md).
`<storage>` lies on the test machine; read it over ssh.

## What this session is

The main session of goal 12, the Shaders track. It writes no code. It holds the topic and the plan, checks results, decides what the
plan answers, and talks to the user. Two sessions do the work. Both run on the test machine and stay there:

| Session | Does | State 09:15 | Reach it |
|---|---|---|---|
| Shaders track (background id 6046e22c) | leads the fixes with workers and fresh reviewers | working; running log `<storage>/topics/shaders-1221/lead-notes.md` | board: `tools/status.py say --to="Shaders track"`; there: `claude attach 6046e22c` |
| Shader code audit (d395ded4) | measured every shader | finished, idle; counts again when PERF.179 lands | same way; its scripts work without it |

Orga is the coordinator (`--to=coordinator`). Graphics has light, haze, anti-aliasing and Bree's ground. House kit has house looks.

## The user's words that steer the work

- "Make sure shader code does what it has, is ultra lean, optimized and at the same time optimal for compilation."
- Missing shaders: "how to fix this once and for all. How to make sure this NEVER happens?"
- "make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders." Judge each for "slow, minimal settings
  laptops and normal big desktops". "May be we need two versions of shaders, if needed. And then put them all together to be warmed
  up and precompiled properly!"
- "we have tokens, we dont have time or machine time". Work in subsessions on Opus at medium effort, higher where it is needed;
  quick Sonnet workers are fine; no Codex except for images.
- The laptop: "Pictures only and in softer mode" (one off-screen picture job at a time, 4 cores, 16 GB). No tests, builds or
  measurements there: its security software killed test processes in the night.

## Landed

- FEAT.723: volumetric clouds are gone. FIX.1416: the glow error that came every frame on Mobile is gone. Main 4d94045b67, 06:08.

## On its way

| Ticket | What | State |
|---|---|---|
| FIX.1415 | the land's detail starts as soon as its shaders are compiled | in the 13:00 bake branch, no allowances |
| PERF.176 | contracts: materials and pipeline features only from their owners | @ 6f7f8e80c6, taken for the package after the bake |
| FIX.1474 | captures keep the world hour, so comparisons mean something | @ 107091d95c, same package |
| PERF.126 | every drawn shader held, found from the tree; the gate fails otherwise | @ 46e03efc1f, code reviewed; after the bake merge main, then its Godot tests, then hand over |
| PERF.179 | dead ground code out, same picture | missed 13:00: the comparison was not valid (moving world hour). Now for the 22:00 bake |
| FIX.1418, PERF.190 | release bakes our shaders; only the drawn outdoor land compiles | wait for PERF.126 |
| PERF.185, 191, 192, FIX.1436 | noise nobody sees is skipped; the cave's second stone read correctly | code reviewed as good; wait for valid captures |
| PERF.181 | rock floor: 6 reads instead of 55 noises | code final @ d11b362b74; waits for FEAT.716, then pictures, then the user's look |
| FIX.1475, FIX.1478 | land clock and figures repeat exactly in captures | 1475: one review says land, second running. 1478: a worker is on it. The comparisons wait for both |

Not started: PERF.18 (run-time guard and counter, the part that covers what no check can foresee), PERF.183 (house walls, agreed with House
kit, on its branch feat/house-kit-parts-1221), PERF.186 (rocks and props), PERF.189 (release size), PERF.193 and PERF.194 (paving
and waves from pictures, after the user's answer on the rock floor), PERF.159 (the waits), PERF.195, FIX.1432, FIX.1439, FIX.1445.

## Results to know

- Audit, 60 shaders: weak laptops 41 fine, desktops 51 fine. The worst are the room floors. Tables: `<storage>/topics/shader-audit-1222/table.md`
  and `findings.md`.
- Two versions of a shader are not needed beyond the two pairs that exist (outdoor land, water) (PERF.182).
- Instruction counts with PERF.179: water floor 99,308 to 60,733, room land 46,823 to 36,076, outdoor land's vertex part 40,060 to 6,324.
- Our own code's cost per pixel on the test machine's small AMD chip, on a busy machine: grass -48 %, lakes in rooms -24 %, far
  rivers -51 %, bare cave walls -17 %, rock floor 16.6 to 4.3 ns near. These compare versions. They are not frame rates.
- Open: no Intel number and no game frame time. FIX.575's goal (half the floor's cost on the laptop) is therefore not shown.
- The bleak land the user saw has two causes: detail that came late (FIX.1415), and haze and tone since 13 December (FEAT.712, Graphics).

## Decisions made while the user slept

- Same picture: at most 1 step of 255, scattered and without a shape, counts as the same; more goes to a blind reviewer, and visible
  or unsure goes to the user. Reversible; told to the user, no answer yet.
- PERF.181 uses one prepared noise tile instead of a layer in the ground arrays. No bake needed.
- FIX.1415's raised limits were refused; Orga agreed and took them out. A limit rises only by the user's word.

## Waiting for the user

1. The rock floor: before and after pictures of 5615 and a large hall, not made yet. PERF.193 and PERF.194 wait for the answer.
2. House walls, and the old noise over scanned rock with the props' gloss (PERF.186): pictures later, before landing.
3. FIX.1415, when it is in play: how fast the ground may fill in, and how the coarse ground looks beyond 60 to 85 units.
4. Intel numbers: one command is ready (`<storage>/topics/shader-audit-1222/laptop-batch/run.sh`), but it is a measurement, which the user has
   ruled out on the laptop. Do not run it without his word.

## Next, in order

1. Read the board and the lead notes. Check what the 13:00 bake landed (FIX.1415), and the package after it.
2. See that PERF.126 goes in soon after the bake; FIX.1418 and PERF.190 follow it. It answers the user's first wish.
3. PERF.179: a valid comparison in time for 22:00, then the audit's recount on main.
4. Bring the user the rock floor pictures.
5. Then PERF.18, so that a shader nobody declared cannot freeze the game.

Traps: "Orga" names two sessions on the board, so write to `coordinator`. Tools older than main 4d94045b67 stop at tickets of the kind BAKE;
use a checkout on main. Before every hand-over run `<storage>/topics/stabilize-1221/quick.sh WORKTREE origin/main`. This session's memory
files stay on the test machine; what matters from them for this track is above.
