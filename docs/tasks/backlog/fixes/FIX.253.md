---
id: "FIX.253"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.253"
owner: "unassigned"
closed: "2026-10-22"
---

# FIX.253 — test_store_check: temp git repo cleanup races (Directory not empty: github.git/objects), flaky in the gate
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- test_store_check never fails on its temp dir cleanup: stop background git work (gc.auto=0, maintenance off) in the test repos, or clean up with retries. Seen 2026-10-22 in the gate of the release-bake landing; passed 3 of 3 on rerun.
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: 2026-10-22
Commit: branch store/thinkpad-folders
Implemented: cause: a push's detached auto gc / maintenance (and the bare remote's receive.autogc) still wrote into the temp repos while the test's TemporaryDirectory was removed. The test repos (bare remote and each store clone) now set gc.auto=0, maintenance.auto=false, receive.autogc=false.
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
Proposed TODO / changelog text: <outcome, reason and remaining check>
