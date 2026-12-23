---
id: "FEAT.740"
kind: "feature"
status: "open"
priority: "P0"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"judgement": "Design reviewed: a release for some platforms leaves the others on their installed version, still working"}
worker_size: "large"
topic_plan: "self"
---

# FEAT.740 — Publish a release per platform: some platforms update while the others stay on their version and keep working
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

## Goal, user's words and today's facts

The user, 2026-12-23, about 18:30 (relayed by the coordinator): "We need to be able to deploy separately" (per platform). Goal: publish a release (delta or base) for some platforms while the others stay on their installed version and keep working. Today's facts (2026-12-23, release 0.3.1, base v0.3.0): a) The 0.3.1 release was blocked for all platforms because GitHub had no macOS runner (macos-15 capacity): the CI job "macOS launcher app" of run 51359011905 (tag v0.3.1) failed 5+ times with "The job was not acquired by Runner of type hosted even after multiple attempts". Linux and Windows were ready but could not be published alone. b) Installed 0.3.0 launchers apply any delta on every platform: src/runtime/launcher/launcher_plan.gd lays the delta's entries over the base by name for all platforms; only engine entries ("engine-<platform>") are filtered per platform (is_for()). No manifest field lets a launcher skip a delta on one platform. c) So a Linux+Windows-only delta would give macOS players the new packs over their old engine and native libraries (native libraries changed between 0.3.0 and 0.3.1), a likely broken game. d) tools/release/delta.py refuses a new release that lacks a pack the base has ("the base has it, the new release drops it"), so a build without engine-macos is refused. e) The macOS launcher app zip (indemma-launcher-macos.zip) is only the fresh-install download on the base release; it is not in the delta (build.sh keeps it out of the manifest). build.sh already has --launcher-app=FILE. Design constraint: it must be safe for launchers already installed (0.3.0 and 0.3.1 behaviour cannot be changed retroactively), e.g. per-platform delta manifests or a platform list the current launcher already honours, plus rollback protection (signed serial) kept intact. No implementation now; design first.
