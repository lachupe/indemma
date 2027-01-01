---
id: "FIX.2517"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2517 — Radeon RX 9070 XT on Windows: every start on Vulkan ends at the ground shader, only OpenGL reaches the game
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## What the player's logs show (2027-01-01)

Request, the user, 2027-01-01: "We seem to have an issie with the radeon cards." The player gave no description. Logs: <storage>/topics/player-reports-0101/rx9070xt-0.6.2 (private, keep out of repositories): one start in full, frame records of twelve. Release 0.6.2, Windows, RX 9070 XT, driver 32.0.32031.5009, 64 GB RAM. - Eight starts on Vulkan from 2026-12-30 to 2027-01-01: seven Forward+ and one Mobile, on full, Laptop-like and Minimum-like settings. None drew a room; the records of each stop during the shader preparation. Four starts on OpenGL (gl_compatibility) all reached the game, the longest 38 minutes at about 60 fps. - The one complete log ends at the last of 613 kinds: 'phase=show index=613 left=1 heavy=true' for land_lit.gdshader. The shader had compiled for about 3.5 s, its first pipelines were made, and the log stops as it is first drawn. No error line, no line of a normal quit. - The two later starts of 2027-01-01 have frame records only. Both stop at the same step: one heavy shader alone, about 3 s of waiting, one piece bound, nothing after. The last of them had the simple land light, so its heavy shader would be land.gdshader (inferred from warm_kinds.json, not logged). - land.gdshader and land_lit.gdshader are the only two heavy kinds and both are land_body.gdshaderinc. So the suspect is the land's shader in AMD's Windows driver. Not proven: no crash report, no Windows event, and the other five Vulkan starts show only that they stopped late in the preparation. - Not memory: 75 GB available, 5.5 GB of video memory used. The graphics card's own time is under 0.5 ms a frame. Wanted from the player: whether the window vanished, froze or the screen went black; the Windows event (Event Viewer, Windows Logs, Application, 'Application Error' at about 19:01 on 2027-01-01: the faulting module, e.g. amdvlk64.dll, and the exception code); whether another driver version behaves the same. Until the cause is known: OpenGL works for this player. data/render/adapter_rules.json could start this card there, which hides the fault and costs the Vulkan-only effects; the user's decision. Beside it, slow start: each bind and show line of the preparation takes 15-16 ms on this machine, the step of the Windows timer, about 20 s over the whole pass. The call that waits is not found yet (report_shader reads memory figures and prints with every line).

## Correction 2027-01-01: memory is not ruled out

The note above says 'Not memory: 75 GB available'. That is wrong. The log's available_mb=75138 is the same in all 1543 lines: Godot's os_windows.cpp fills 'available' with CommitLimit, the most Windows could hand out (63.9 GB RAM plus about 9.5 GB page file), not what is left. rss_mb, peak_mb and swap_mb are -1 on Windows. So the logs say nothing about how much main memory was free or what the game used. Only video memory is known: 5.5 GB by the engine's count. A shortage is unlikely with 64 GB but not excluded: in FIX.1320 (Radeon 740M, Linux) the game grew to 21 GB in the same preparation. Ask the player also for the game's memory in Task Manager just before it stops.
