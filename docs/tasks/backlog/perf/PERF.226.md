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
here, are compiled before the view. The rest come after it, the way a cut-short start's noted kinds do. Another engine, device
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
The first stamp with per-kind proofs is written by the first pass after this lands, so that start still compiles everything.

## Handoff / resume

Updated: 2026-12-26
Next action: implementation.

## Proposed change to ADR 0478 (not decided; the user's)

Item 8 gains: "A start whose stamp differs only in the game's version, the shipped kinds or the shaders' text holds for the
kinds whose own shader text or code settings differ from the stamp's, and for kinds the stamp does not name; the others go
to the tail as on a warm start." Item 7 gains: the stamp names each compiled kind with a hash of what it was compiled from.
Why it fits the rule's intent: nothing whose text is new to this machine is let into play uncompiled. What it assumes: a
kind whose shader text, engine, device and view are unchanged is still in the pipeline cache.
