---
id: "PERF.207"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Switching anti-aliasing compiles no pipeline on Mobile and Forward+; the next start stays warm (shader_warmup_smoke)"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "test_fact_owners.py"
deep_check: "shader_warmup_smoke"
landed: "eca043cb2fcb 2026-12-26"
landed_work: "eca043cb2fcb"
implementers: ["Shader", "fbdd83b1-4529-51e6-b165-46e239402316"]
review: {"reviewer": "independent reviewer (fresh context)", "model": "opus", "day": "2026-12-26", "sha": "eca043cb2fcb", "verdict": "land", "check": ["shader_warmup_smoke"], "measured": "pipelines when anti-aliasing is switched: 0 before, 0 after", "source": "storage/topics/shaders-1221/200-207-review.md", "landed": "eca043cb2fcb 2026-12-26", "topic": {}, "recorded_by": "fbdd83b1-4529-51e6-b165-46e239402316"}
closed: "2026-12-26"
---

# PERF.207 — Screen-space anti-aliasing and debanding switch through FeatureGroups, compiled before they show
## Goal and scope

Request: the user, 2026-12-21 (brief of the Shaders track, <storage>/topics/shaders-1221/BRIEF.md): "warm up missing shaders and how to fix this once and for all. How to make sure this NEVER happens?". Found while merging PERF.176 with the 13:00 bake branch (prep/bake1300-1222): FEAT.706's src/runtime/render/anti_aliasing.gd (AntiAliasing.lay) writes the viewport's `screen_space_aa` and `use_debanding` itself, at start (map_explorer.gd, renderer_choice.gd) and in play from the graphics dialog (graphics_dialog.gd:442, :520). Neither FeatureGroups nor FeatureWarm knows these switches. On Mobile, screen-space AA flips the post-pass bit, which re-queues every surface the first time it is set (adviser A4, <storage>/topics/shaders-1221/step1-advice.md), so a switch in play can compile pipelines after it shows.
Outcome: the screen-space AA and debanding switches belong to a FeatureGroups group; FeatureWarm compiles the group's pipelines before a switch shows (at start and when the dialog changes it); AntiAliasing asks the owner instead of writing the viewport itself; render.global_features lists anti_aliasing.gd as `known` with this ticket as remover until then.
Depends on: PERF.176 (the row) and FEAT.706 landed.
Constraints: ADR 0478 (a global feature is compiled before it shows), ADR 0212 (`known` lists only shrink). No change of looks.

Fact and owner: render.global_features (owner src/runtime/render/feature_groups.gd).

## Acceptance

- AntiAliasing no longer writes screen_space_aa or use_debanding itself; the switch goes through FeatureGroups and is compiled by FeatureWarm before it shows.
- render.global_features has no `known` entry for anti_aliasing.gd.
- Switching anti-aliasing in the graphics dialog on Mobile, Forward+ and Compatibility compiles nothing after the new setting shows.

## Validation

Fast: tools/facts.py check; tests/test_fact_owners.py; the feature probe (tools/feature_probe.gd --at=feature_warm). Deep: Mobile: switching anti-aliasing in the graphics dialog shows no pipeline compile after the switch shows (the PERF.18 counter once it exists).

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead. The merge worker had first put anti_aliasing.gd in the row's `allow` list (as an owner); the lead moved it to `known` with this ticket, because its in-play switch is not compiled before it shows.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: none
Validation: none
Next action: one worker after PERF.176, FEAT.706 and PERF.126 land.
Blockers / unverified: whether the start's first AntiAliasing.lay runs before the warm-up is not checked.

## Note 2026-12-22

Fresh reader of PERF.176's merge (F1, <storage>/topics/shaders-1221/176-merge-look.md): render.anti_aliasing's forbid allows only anti_aliasing.gd to write screen_space_aa/use_debanding, so once FeatureGroups writes them that row goes red. This ticket also moves that row's allow to feature_groups.gd, or narrows render.anti_aliasing to owning the choice (Auto, Off, FXAA, SMAA). Until then a branch that edits anti_aliasing.gd:21-22 is refused by the handover check naming feature_groups.gd; a Duplicate-touched: trailer lets it through.

## The user asked for this 2026-12-24

The user: "Would it be possible to reapply shader warm-up after graphics settings change? When user actively changes them. Warn, run warmup." FeatureWarm does it for water, atmosphere, terrain lighting, ambient occlusion and reflections; this row is one of the two known gaps. Do PERF.200 and PERF.207 together, after PERF.216's land shader.

## Dependency taken from this record's own text, after the land shader, together with PERF.200 (2026-12-25)

Depends on: PERF.216

## Note 2026-12-26

Acceptance line 1 replaced 2026-12-26 by the Shaders track lead, after measuring (tools/feature_probe.gd, Mobile and Forward+, each way; logs storage/topics/shaders-1221/probe-200.log, probe-200b.log): anti-aliasing and debanding compile no pipeline of the drawn kinds, so they switch at once and AntiAliasing stays an allowed owner. SMAA's own first frame takes 63 to 76 ms, once: accepted. New: changing them no longer makes the next start cold (they left the warm-up's stamp).

## Independent review 2026-12-26 · e4ee93581431 · independent reviewer (fresh context)

- reviewer: independent reviewer (fresh context)
- model: opus
- day: 2026-12-26
- sha: e4ee93581431
- verdict: land
- check: shader_warmup_smoke
- measured: anti-aliasing and debanding switches: 0 pipelines on Mobile and Forward+; the next start was cold after a change, now warm
- source: storage/topics/shaders-1221/200-207-review.md
- recorded_by: fbdd83b1-4529-51e6-b165-46e239402316

## Independent review 2026-12-26 · e4ee93581431 · independent reviewer (fresh context)

- reviewer: independent reviewer (fresh context)
- model: opus
- day: 2026-12-26
- sha: e4ee93581431
- verdict: land
- check: shader_warmup_smoke
- measured: pipelines when anti-aliasing is switched: 0 before, 0 after
- source: storage/topics/shaders-1221/200-207-review.md
- recorded_by: fbdd83b1-4529-51e6-b165-46e239402316

## Independent review 2026-12-26 · eca043cb2fcb · independent reviewer (fresh context)

- reviewer: independent reviewer (fresh context)
- model: opus
- day: 2026-12-26
- sha: eca043cb2fcb
- verdict: land
- check: shader_warmup_smoke
- measured: pipelines when anti-aliasing is switched: 0 before, 0 after
- source: storage/topics/shaders-1221/200-207-review.md
- recorded_by: fbdd83b1-4529-51e6-b165-46e239402316
