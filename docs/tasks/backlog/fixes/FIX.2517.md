---
id: "FIX.2517"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "Close the tickets, I will reopen if needed", "day": "2027-01-02", "source": "chat with the Optimization session", "recorded_by": "8378c501-9248-5fc2-ba5e-bacd848d9b91"}
closed: "2027-01-02"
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

## Limits, presets and a lead in Godot's shader optimiser (2027-01-01)

Limits: no contradiction. The shader (v0.6.2, land_lit flattened: 2503 lines) uses 14-15 textures, about 22 KB of plain uniforms, 8 varyings and no compute; 4294967295 in the log is AMD reporting no limit. The list says nothing about the driver's compiler. Settings of the eight Vulkan starts (time in the run name, UTC), all ended the same way: - 30 Dec 15:32 and 31 Dec 08:42, Forward+: Full. - 31 Dec 09:21, Forward+: as Laptop (scale 0.75, 60 fps, medium textures, low water, 2 cascades). - 31 Dec 09:24, Forward+, and 09:27, Mobile: as Minimum (scale 0.5, 30 fps, land detail off, map light, no shadows). - 1 Jan 17:59 and 18:07, Forward+: as Full. - 1 Jan 18:10, Forward+: as Minimum but high model textures. Lead, not proven for our shader yet: Godot 4.7 runs every Vulkan shader through the library re-spirv. In May 2026 it wrote invalid SPIR-V that crashed AMD's Windows driver (amdvlk64.dll) inside pipeline creation: godotengine/godot#119724, fixed in the version that 4.7.2 carries (29a77fc). That version still has an open fault of the same kind (wrong dominators): a function that returns early before setting its `out` value gives invalid SPIR-V; fix in MrJackSpade/godot pull request 1, seen there on Adreno. The OpenGL path does not use re-spirv, which fits OpenGL working. Our ground shader has one such function by reading: far_use (land_shell.gdshaderinc) returns 0.0 before it sets `at` and `lod`. Test without a Radeon: a scratch engine build writes out the SPIR-V before and after re-spirv, and spirv-val checks it (<storage>/perf/radeon-0101). Waiting for package bake0101b to let the machine go.

## Reproduced outside Godot (2027-01-01)

re-spirv as 4.7.2 ships it (29a77fc), run alone on far_use and far_walk of v0.6.2 (land_shell.gdshaderinc, copied into a small fragment shader): the input is valid, the output is not (spirv-val: an id 'does not dominate its use'). With the patch of MrJackSpade/godot pull request 1 the output is valid. With our code unchanged but for 'at' and 'lod' set at the top of far_use the output is valid without the patch. Cause in re-spirv.cpp: Shader::process numbers blocks by a walk of the flow graph, and optimizerDoesInstructionDominate takes those numbers for dominance. Programs and files: <storage>/perf/radeon-0101/tools. Fix: branch fix/2517-far-use-0101 (one worktree: mume3d-trace-307), not handed over. Still open: the whole ground shader and every other shader through the engine (waits for the machine), and a start on a Windows PC with a Radeon; that the driver ends because of this is not proven.

## Every shader checked; fix ready (2027-01-01)

Asked by the user: 'fix our broken code and then do one run over all our code'. A scratch build of Godot 4.7.2 wrote out every module given to the driver while all 89 shader files and 24 of Godot's own materials were drawn; spirv-val (vulkan1.2) checked them, and re-spirv was run again on every scene module with up to 20 sets of specialization constants. With the fix: 0 bad on Forward+ and on Mobile. Control, land.gdshader and land_lit.gdshader as released in 0.6.2: bad on both (handed to the driver: 10 modules on Forward+, 8 on Mobile). NVIDIA accepted them all. far_use was the only function of the kind; tests/test_shader_outs.py now guards the pattern. Programs, captures and results: <storage>/perf/radeon-0101 (run.sh, check.py, check-all.txt, check-mobile.txt). Not proven: that the player's starts ended because of this. Needed: one Vulkan start on that PC with the release that holds the fix; if it still ends, the 'Application Error' entry of the Windows Event Viewer.

## Note 2027-01-02

Landed on main in 3ee9294987 (2027-01-01). Open until the Radeon player starts once on Vulkan with the next release; if it still ends, ask for the Event Viewer 'Application Error' entry.

## Closed by the user, 2027-01-02

> Close the tickets, I will reopen if needed

Source: chat with the Optimization session. Recorded by 8378c501-9248-5fc2-ba5e-bacd848d9b91.
