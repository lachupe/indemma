---
id: "FIX.574"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.574 — A passed stale probe is not remembered: every landing after a Godot-code change re-runs it (a trial bake, ~15 min)

## Goal and scope

The user, 2026-11-20: "Do this small bake improvement ticket on the side asap. bake is what holds us back".
After FIX.572 changed a .gd the bake's Godot steps also run (src/runtime/map/cover_codecs.gd), bake/stale.py said
"godot code changed: unknown until probed" on every landing, even docs-only ones. land.sh then ran bake/release.sh --probe,
which with no kept release for the current world falls back to a full trial bake (~15 min). A passed probe was not
recorded anywhere, so the next landing on the same bake and the same code probed again.

## Fix

stale.status(): when only the Godot code changed and a probe already found this bake (manifest key) unchanged under these
Godot code keys, the answer is fresh. The memory is <storage>/release-keep/probed.json (machine local, the last 20),
written by `stale.py probed-ok`, which land.sh calls after a passed probe. A new bake or any other Godot code is a new
signature, so the memory never says fresh for a code state no probe ran. Test: tests/test_bake_stale.py
test_a_passed_probe_is_remembered_for_the_same_bake_and_code_only.

Left (not in this ticket): the probe's fallback to a trial bake when no release keep holds the world (landings that adopt
a preview bake with --bake-from leave no release keep).

## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
