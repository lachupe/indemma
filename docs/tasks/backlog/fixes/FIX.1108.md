---
id: "FIX.1108"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1108 — Release CI: native_store.py imports bake.shared.gzip_io but the store-libraries job checks out only tools/release (ModuleNotFoundError since c40ec2979d)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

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

## Found 2026-12-12 (release worker, run 48921410803)

CI job "store the libraries by key" fails since c40ec2979d: tools/release/native_store.py imports bake.shared.gzip_io, but the job sparse-checks out only tools/release (release.yml:471), so ModuleNotFoundError bake. The next v* tag run fails the same way. Root fix: one owner of the gzip writer that tools/release can reach (or the sparse paths include what native_store imports), plus a test that native_store imports from a tools/release-only checkout. v0.2.0 stored CI's native-macos-b1a610d1ef7ba04f by hand (sum checked).
