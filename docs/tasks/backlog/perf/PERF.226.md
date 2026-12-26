---
id: "PERF.226"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "shader cache worker"
verification: {"measurement": "the first start after the next update holds only for changed and new kinds; its log line gives the count and the seconds"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_warmup_smoke"
deep_check: "the next update's first start on the laptop"
implementers: ["fe32b205-4b57-4341-aefa-1056c65ffa0d", "shader cache worker"]
stage: "in-progress"
branch: "fix/perf-226-recompile-only-changed"
worktree: "perf-shader-cache-writes-1226-d45e63"
assignment: {"session": "fe32b205-4b57-4341-aefa-1056c65ffa0d", "name": "shader cache worker", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "perf-shader-cache-writes-1226-d45e63", "branch": "fix/perf-226-recompile-only-changed", "started": "2026-12-26T11:57:50Z"}
---

# PERF.226 — An update recompiles only the shaders it changed: the start holds for those kinds alone
## Goal and scope

Request: the user, 2026-12-26: "Again, shaders are not compiled. I just left blue mountains and went outside." They then chose
to have all three causes fixed; this is the second: the full recompile after an update.
Outcome: after an update only the kinds whose shader text (with includes) or code settings changed, and kinds never compiled
here, are compiled before the view; a switched lighting group or a raised recipe number holds everything. The rest come after it, the way a cut-short start's noted kinds do. Another engine, device
or view setting, a missing or shrunk pipeline cache, or a shrunk shader cache still hold everything.
Depends on: PERF.225.
Constraints: ADR 0242, carried in ADR 0478 items 7-11. Its item 8 ("every field matches") has to change; the change is a
proposal for the user.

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
Not covered: an update that changes how the warm-up or the renderer draws a kind (its pass, target or instancing
specialization are not in the kind's id), and framebuffer settings other than MSAA, TAA and the shadow atlas. Such a kind
would compile after the view without a hold. A resumed start that compiled nothing makes no held save.

Review of dbe52dc508 (2026-12-26, hold): F1-F7 fixed. A change of the lighting groups or of `ShaderWarmup.RECIPE` holds
everything; a kind trusted and then compiled after the view is logged and leaves no stamp; only drawn kinds are recorded.
`RECIPE` is raised by hand when the pass, target, instancing or the way a kind is drawn changes. No test fails when it is
not: that needs a recorded golden or a comparison of source text, both forbidden by the project's test rules. The growth
check counts shader cache files, so it sees source compiles, not pipeline-only ones.

Proposed wording for ADR 0478 (a draft, not decided; the user's):
- Item 7, add: "The stamp also names, for each kind that was drawn, a hash of its shader's text with includes and of the
  code settings, and the warm-up's recipe number."
- Item 8, add: "A start whose stamp differs only in the game version, the warm list or shader text holds the world for the
  kinds whose hash is new or changed; the others are drawn after the view, without a hold. Another engine, device, view
  setting, lighting group or recipe number, or a missing or shrunk cache, holds for every kind."
- Item 9, add: "Such a start is checked like a warm one: a shader compiled after the view for a kind it did not hold for
  takes the stamp away, and the next start holds."

## Handoff / resume

Updated: 2026-12-26
Next action: green smokes, re-review, then the user's word on the ADR 0478 change.
