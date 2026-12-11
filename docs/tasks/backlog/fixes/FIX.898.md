---
id: "FIX.898"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/898-hidden-present"
---

# FIX.898 — A hidden or covered game window must not block on present (1 fps for 24 min, 12-04)
## Goal and scope

While the game window is hidden or covered (another workspace), the game must not block on present, so the link keeps up (MUME's text,
telnet answers and sent lines are handled every frame, not once a second). While unseen: low-processor mode or skip the draw when the
window is not visible (e.g. no blocking present while hidden: vsync off plus a sleep). Owned: the window/main loop's visibility handling
in src/ (find the owner with `tools/facts.py who`).

Evidence (checked): on arch, user://logs/frames*.jsonl, 2026-12-04 11:08-11:32: 1445 consecutive frames of ~1002 ms, all in `draw`,
waiting on the present/GPU fence (`drm_syncobj_array_wait_timeout`), then normal ~30 ms frames. Inference: the window was not visible
and the compositor held each present for its 1 s timeout, so the game ran at 1 fps for 24 minutes. Source:
<storage>/coordinator/FABLE-input-first.md section 1e (:61-66, :161); leftovers item B2.

Fact and owner: new if a rule is added; else none.

## Acceptance

- With the window hidden or covered the frame loop does not wait on present for a second per frame; text and sent lines are served at
  the normal rate (a smoke or a probe with the window not shown, counting frames per second).
- Shown again, drawing resumes at once with no visible hitch or resize artefact.

## Validation

A probe that hides the window (or runs it unmapped) and counts frames over 10 s; quick gate. Live check by the user: switch workspace
for a minute while the game receives text.

## Decisions and evidence

Proposed priority P1 (Fable: cheap, and it is exactly "stuck in the draw cycles"). After the link thread (B1) it would only delay a
picture nobody sees, but is still worth the fix.

## Handoff / resume

Updated: 2026-12-04 (text only, from storage/coordinator/FABLE-LEFTOVERS.md)
Commit: none (record only)
Implemented: nothing
Validation: none
Next action: find how Godot reports the window as hidden here (Wayland/Hyprland occlusion may not be reported: then use focus or a
frame-time heuristic: frames over 500 ms in draw for N frames switch to low-processor and a sleep), then build the probe.
Blockers / unverified: whether the engine can know the window is covered on Hyprland.

### 2026-12-04: slice of PERF.50

A hidden-window present block is one of the blocked frames PERF.50 must see and cut (its slice 7). The link thread there (part e) is
optional and awaits the user; the native key readers and C++ client engine are on hold.
The user, 2026-12-04 ~19:50: "About the C++ engine, lets no push this right now. Points: * transcript stays an issue * keybinds are ugly * networking is in c++ already, client directly should not have any issues, i guess? * engine in C++ will requre a rewrite in case we manage to go web, right? webassembly wont work, right? So, we got to focus on frame time, async processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we need C++ engine etc. Write everything down in tickets (update PERF tickets), align with laptop and second agent on arch. Push for stabilization, but we shall place this topic higher on priority list." Earlier: "Player keypresses MUST be processed instantly."
Updated: 2026-12-04 (branch fix/898-hidden-present, after a Fable read)
Commit: see the branch (trailer Refs: FIX.898, not Fixes: the ticket stays open until proven live)
Implemented: UnseenWindow (src/runtime/render/unseen_window.gd, fact window.unseen_draw), added by MapExplorer only as the
game's main scene. Once the window has had the keyboard and lost it, held presents in a row (each 0.5 s or more, frame_pre_draw
to frame_post_draw; 3 s together, 10 s with the pointer inside) stop the drawing (render_loop_enabled off) and put the loop in
low-processor mode at the frame cap; drawing again at once on the keyboard, the pointer, a key, or a probe 1 s after stopping
whose 3 frames go through (each held probe doubles the wait, up to 60 s). Vsync and the swapchain are not touched.
Validation: tests/unseen_window_smoke.gd (the rules with fed-in present times; ~145 frames a second while stopped, 30 at a cap
of 30), on the laptop.
Next action: the coordinator closes this ticket only after, on arch:
`tools/godot_slot.sh ./run.sh --script tools/unseen_window_probe.gd -- --seconds=40 --hide-at=10 --show-at=30`
(verdict=ok, focused=false while hidden) and the user's live check (switch workspace for a minute while text arrives).
Blockers / unverified: the whole fix rests on Hyprland/XWayland taking the keyboard away on a workspace switch (a window with
the keyboard is never stopped); whether the first frame after showing again is clean on NVIDIA.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: e279474128 UnseenWindow landed, a4acd2f862 PERF.53; arch probe and live check owed
