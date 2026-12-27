---
id: "PERF.226"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance"
verification: {"measurement": "the first start after the next update holds only for changed and new kinds; its log line gives the count and the seconds"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_warmup_smoke"
deep_check: "the next update's first start on the laptop"
review: {"reviewer": "independent review agent (third review)", "model": "Claude Opus", "day": "2026-12-26", "sha": "59157ce44f", "verdict": "land", "check": ["shader_warmup_smoke"], "measured": "view after an update 262.6 s with a full hold to 58.2 s; 7 kinds held, 507 trusted (laptop, 2026-12-27)", "source": "<storage>/topics/performance-check-1226/review-225c.md", "topic": {}, "recorded_by": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8"}
implementers: ["927ad807-151c-5fc8-8bcf-b5815dc2ebac", "Performance", "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "fe32b205-4b57-4341-aefa-1056c65ffa0d", "shader cache worker"]
stage: "handed-over"
branch: "fix/shader-release-1227@51c1ee8a8b"
worktree: "mume3d"
stage_note: "PLEASE LAND sent 2026-12-27 05:10; landing gate 9 of 9, laptop proof passed; lands together with PERF.225, 226, 254, FIX.1830"
assignment: {"session": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "name": "Performance", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/shader-release-1227@51c1ee8a8b", "started": "2026-12-27T04:10:15Z"}
---

# PERF.226 — An update recompiles only the shaders it changed: the start holds for those kinds alone
## Goal and scope

Request: the user, 2026-12-26: "Again, shaders are not compiled. I just left blue mountains and went outside." They then chose
to have all three causes fixed; this is the second: the full recompile after an update.
Outcome: after an update only the kinds whose shader text (with includes) or code settings changed, and kinds never compiled
here, are compiled before the view; a switched lighting group or a raised recipe number holds everything. The rest come after it, the way a cut-short start's noted kinds do. Another engine, device
or view setting, a missing or shrunk pipeline cache, or a shrunk shader cache still hold everything.
Depends on: PERF.225.
Constraints: ADR 0242, carried in ADR 0478 items 7-11. Its items 7-9 are revised by ADR 0561.

## Acceptance

- A start after an update that changed one shader holds the view for that shader's kinds and new kinds only.
- A start after another engine, device or view setting holds for every kind.
- A kind whose shader text differs from the stamp's is never let into play uncompiled.

## Validation

Smoke `shader_warmup_smoke`. Live: the first start after the next update says how many kinds it holds for.

## Decisions and evidence

From the laptop log of 2026-12-26 12:18 (7f443584cd to 9183736409): 405 kinds, 380.7 s, of it quiet waits 293.2 s, marker
32.7 s, binding 17.3 s, paused 22.2 s. 119 kinds used a changed shader, 286 did not (169 standard materials, 4 nodes, 113
project shaders). Estimate, not measured: about 200 s of the 381 saved.
A matching old stamp gets the per-kind list once a warm pass has drawn its kinds; after an update that changes a shader, the
warm list or the version before that, the first start still compiles everything.

Checked against the plan's batch 1 rules (2026-12-26). Compared before a kind counts as compiled here: engine, device (renderer
method, vendor, adapter, driver), view settings, pipeline cache validity and size, and per kind the shader file with its
includes plus the code settings. Standard materials and nodes carry their flags in the kind's id. Unreadable includes and
unknown paths are compiled again; added and renamed shaders are new ids; skipped kinds are still drawn after the view.
A resumed start that compiled nothing makes no held save.

Review of dbe52dc508 (2026-12-26, hold): F1-F7 fixed. A change of the lighting groups or of `ShaderWarmup.RECIPE` holds
everything; a kind trusted and then compiled after the view is logged and leaves no stamp; only drawn kinds are recorded.
Not compared by itself: how the warm-up or the renderer draws a kind (its pass, target and instancing specialization are not
in the kind's id), and framebuffer settings other than MSAA, TAA and the shadow atlas. For the drawing, `ShaderWarmup.RECIPE`
is raised by hand; a raised number alone makes a start cold, and a missing one counts as 1. No test fails when it is not
raised: that needs a recorded golden or a comparison of source text, both forbidden by the project's test rules. The check in
the tail counts shader cache files, so it sees source compiles, not pipeline-only ones.

Left, not built (N2 of the review): any compile during an update start's tail takes the stamp away, so the next start holds
everything. Safe, only slow.

The change to ADR 0478 items 7-9 is ADR 0561. The user's words, on three offered lines: "All three"; the line for this ticket
was offered text: "I also make an update recompile only the shaders it changed".

## Handoff / resume

Updated: 2026-12-26
Branch fix/shader-release-1226-c @ 50ca7aceb0 (with PERF.225 and FIX.1830). Smokes as PERF.225's record says.
Third review: land, on one branch. ADR 0561 lands with it.
Next action: the laptop proof (storage topic performance-check-1226, prove-225/run.sh 226). Not handed over until then.

## Note 2026-12-27

Laptop proof @ 50ca7aceb0 (<storage>/topics/performance-check-1226/prove-225/run-1227-022625): after an update 7 kinds were held, all from spirit.gdshader, 507 were trusted, and the view came after 58.2 s against 262.6 s with a full hold.

## Independent review 2026-12-26 · 59157ce44f · independent review agent (third review)

- reviewer: independent review agent (third review)
- model: Claude Opus
- day: 2026-12-26
- sha: 59157ce44f
- verdict: land
- check: shader_warmup_smoke
- measured: view after an update 262.6 s with a full hold to 58.2 s; 7 kinds held, 507 trusted (laptop, 2026-12-27)
- source: <storage>/topics/performance-check-1226/review-225c.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Note 2026-12-27

Laptop @ 574ffc95aa, on a copy of the user's game folder whose stamp an older build wrote: verdict build_changed, all 517 kinds held, view after 361.8 s. So the FIRST start after the release that brings this still holds for everything, once; the shorter hold (58.2 s) comes from the update after that. The next start of the same build was proven warm, view after 29.2 s.
