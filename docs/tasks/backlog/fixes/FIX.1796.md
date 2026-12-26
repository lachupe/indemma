---
id: "FIX.1796"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Cave openings: FIX.1796 + FIX.1769"
verification: {"scenario": "Way 106718 south reads as a way: a closed door when shut, the open way when the door is open"}
topic_plan: "self"
fast_check: "test_cave_shell"
deep_check: "picture of 106718 south with the door open"
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "opus", "day": "2026-12-26", "sha": "fc127ae8e543", "verdict": "land", "check": ["test_cave_shell_shipped.py", "test_cave_shell.py"], "source": "<storage>/bugfix-1226/1796-review.md", "topic": {}, "recorded_by": "97f8905a-8b74-4ed8-ab46-f626f9a9d957"}
implementers: ["97f8905a-8b74-4ed8-ab46-f626f9a9d957", "Bugfixing laptop", "Cave openings: FIX.1796 + FIX.1769"]
stage: "baking"
branch: "claude/fix-1796-way-ends-1226@fc127ae8e543e066206e3c37c863e60b63da5f6b"
worktree: "me-1466-cottage-d16270"
stage_note: "package nb2-1226"
assignment: {"session": "97f8905a-8b74-4ed8-ab46-f626f9a9d957", "name": "Cave openings: FIX.1796 + FIX.1769", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "me-1466-cottage-d16270", "branch": "claude/fix-1796-way-ends-1226@fc127ae8e543e066206e3c37c863e60b63da5f6b", "started": "2026-12-26T11:19:06Z"}
---

# FIX.1796 — Way 106718 south: the framed doorway is filled by brown rock, the flat end of the cave shell's way-out stub 1.38 m past the window
## Goal and scope

Request: Bugfixing lead, 2026-12-26, from FIX.935's sweep (see Decisions and evidence).
Outcome: Way 106718 south reads as a way, not a wall; every cave shell way-out end is checked the same way.
Depends on: none
Constraints: root cause over the whole map, no clamp or special case.

Fact and owner: cave shell geometry, bake/cave_shell/

## Acceptance

- No flat end of a cave shell way stands in an opening within the figure's reach past the window, counted over the whole map.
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

## Decisions and evidence

2026-12-26, from FIX.935 (storage/topics/bugfixing-1224b/935-findings.md): bake/cave_shell/field.py, STUB_PAST = 1.2, stub(), way_end(). In an older sweep cave shells stopped 65 faces: at least 46 at 0.6 to 1.5 past the window, 17 before it in real rock; those 17 need their own look. Whether a player reads it as a wall is not established. Picture /home/aza/mume/storage/rented/results/main-1226-044913-2045558/pics/e106718.png.

## 2026-12-26 pictures and new scope

106718 south itself is right: the brown shape is the way's closed rubble door; opened, the way is clear (pictures on 6db5f383fb). The ticket is now the about 100 flat way-out ends with no door leaf, about 1.2 past the side (111942 west, 2092 east), which read as a plain wall, and the sweep's 17 faces with rock before the window (not yet sorted). Scope set by the Bugfixing lead.

## 2026-12-26 the 37 swept shell faces: no rock fault, do not sweep again

The stored sweep (probe-935-ways) holds 37 shell faces, all hidden ways. Read with the found way's cut and each storey at its own height: 36 are clear from 1.5 before the side to 1.5 past it; 10333 east is grazed by 1 ray of 9 at 1.45 before. Accepted by the coordinating session. Faces (room direction): 10333 e, 10348 s, 104840 w, 105323 s, 105468 s, 105602 w, 105928 w, 106275 e, 106718 s, 107236 e/n/w, 107351 e, 107868 w, 107995 s, 108009 e, 108616 e, 108895 e/w, 109056 s, 109284 e, 110401 s, 110726 w, 111069 n, 111248 w, 111548 w, 112029 w, 112048 s, 112598 w, 1142 w, 114200 e, 1144 n, 116048 e, 119472 w, 119656 n, 123211 n, 17540 w.

## 2026-12-26 FEAT.754 overlap: none

FEAT.754 answered through the coordinating session: its openings do not change way ends without a door leaf and it plans nothing there. The blind ends are FIX.1796's alone.

## Independent review 2026-12-26 · fc127ae8e543 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: opus
- day: 2026-12-26
- sha: fc127ae8e543
- verdict: land
- check: test_cave_shell_shipped.py, test_cave_shell.py
- source: <storage>/bugfix-1226/1796-review.md
- recorded_by: 97f8905a-8b74-4ed8-ab46-f626f9a9d957

## 2026-12-26 Validation and handoff

Map (test_cave_shell_shipped.py): 113 blind ways: 91 end in the dark, 16 have a hollow that carries on, 5 are shut flush at the side by a built room's footprint of another floor or a house (60218, 37391, 116613, 123176, 123174: no end is made; 60218, 37391 and 116613 still show lit rock, a separate fault in cut_into()'s built clip), 1 has rock rolled below eye height (5402); 0 lit or holed. Before the fix 91 of 113 ended in lit rock on the first form of the test. Gate passed at fc127ae8e5. Needs the cave shell bake; after it picture 111942 west and 2092 east. No picture yet.

## 2026-12-26 red run of the final map test

The final map test run on the code without the fix: 113 blind ways, 91 lit or holed; with it, 0.

## Note 2026-12-26

Lands with fix/bugfixing-laptop-1226b @ f69b1d5c6e0a9aa2193e85bbd62337c72ad71dc4, together with FIX.1892; landing gate passed on that SHA.

## Cave walls drawn black, found and cured 2026-12-26

The dark end of 6e239c48ec wrote FOG inside "if (lost_face)" in cave_shell_top.gdshader. A FOG write anywhere sets CUSTOM_FOG_USED for the whole surface; Godot 4.7.2 (forward+) then multiplies each pixel that wrote none by 0, so all cave rock came out pure black, in first person on 1226d @ 14946d5e74. Not seen before because the pictures of this ticket (10:50) are older than that commit (11:05) and no test looks at the drawn rock. Cure: the line is gone, the fog under rock is as dark as what lies behind; tests/test_shader_fog.py is red before and green after. Commit 990babc7c0 on fix/1796-cave-fog-1226, gate and pictures running. Bake maintenance told to hold 1226d.

## Pictures of the cure, 2026-12-26

990babc7c0: 784, 37221, 111942 west, 2092 east, 17294 west and 784 from above are lit rock again, no pixel pure black (laptop storage/bugfix-1226/1796-fog-pics/sheet.png). Handed to Bake maintenance as a no-bake follow-up. The dark ends show only after the bake: look at 111942 west and 2092 east then.
