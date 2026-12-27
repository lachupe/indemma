---
id: "PERF.250"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
verification: {"measurement": "On the same bindings compare repeated key lookups and full-list reconstruction count. Keep display and controls identical."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Compare all aim key contexts, release, arguments, unbind and rebinding. Check displayed text and avoid per-refresh entries."
deep_check: "Compare repeated target bar hint lookups on default bindings and verify the actual target bar on refresh."
review: {"reviewer": "review250", "model": "gpt-6.3-astra", "day": "2026-12-27", "sha": "676965594813", "verdict": "land", "check": ["fight_keys_smoke"], "measured": "60 flee key lookups on Arch, list 13917 us and indexed 24 us. All 256 checks passed.", "remaining": "Online laptop effect unmeasured.", "source": "<storage>/topics/runtime-review-1227/review250.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "handed-over"
branch: "perf/250-target-1227@6769655948"
worktree: "mume3d-perf250-1227"
stage_note: "InputBindings lookup for the target bar. Independent of crowd work. Landing checks green. Laptop frame-time effect unmeasured."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-perf250-1227", "branch": "perf/250-target-1227@6769655948", "started": "2026-12-27T01:18:12Z"}
---

# PERF.250 — Resolve the target bar aim and flee key once without rebuilding the bindings list
## Goal and scope

The user asked on 2026-12-27 for a critical review of repetitive runtime work and fixes.
InputBindings owns key layout. TargetBar reads the first eligible PLAY aim chord for the flee key or falls back to flee.
The target bar scope measured 3.89 ms median over 33 online steps, including other work.

## Acceptance

- Preserve the first PLAY aim key with arguments, ignore releases and non-key entries, and preserve the ordinary flee fallback.
- Rebinding and removal take effect on the next lookup without rebuilding the complete key list on each refresh.
- Compare old and new work on identical bindings and verify rendered key text.

## Validation

Exercise the target bar and binding changes with a focused smoke and count entries calls. Report the scope of any synthetic timing.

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

## Independent review 2026-12-27 · 676965594813 · review250

- reviewer: review250
- model: gpt-6.3-astra
- day: 2026-12-27
- sha: 676965594813
- verdict: land
- check: fight_keys_smoke
- measured: 60 flee key lookups on Arch, list 13917 us and indexed 24 us. All 256 checks passed.
- remaining: Online laptop effect unmeasured.
- source: <storage>/topics/runtime-review-1227/review250.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d
