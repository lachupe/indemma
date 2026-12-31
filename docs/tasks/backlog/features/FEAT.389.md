---
id: "FEAT.389"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# FEAT.389 — Pilot batch recovery on three ordinary landing packages

Type: task
Depends on: FIX.680, FIX.671, FEAT.391
Rollout: [Batch recovery](../../batch-resume/spec.md)

## Goal and scope

The coordinator pilots recovery on the first eligible normal landing after the fixes and status command land, then records a total of three ordinary packages. The worker supplies the branch, exact SHA and plain gate evidence for implementation changes.

## Acceptance

- Each observation records package, revision, selected restart and reason, elapsed stage and gate times, any retry, and eventual landing outcome.
- Compare against the existing planner. For missing evidence, changed inputs, a moved main, or a mixed world, use the existing validation and conservative path. Stop piloting on an unexplained disagreement and record the rollback decision.
- Keep the coordinator as sole integrator and bake owner. Use ordinary work for the pilot and disposable fixtures for induced failures. Visual verdicts and user acceptance continue through the existing workflow.

## Validation

Exercise interruptions, a test-only fix, a changed bake input and a moved main on fixtures before enabling the first pilot. Distinguish observed live retries from fixture-only cases in the report.

## Decisions and evidence

One session owns a coherent batch and resumes the same named package. A clean test-only retry should run zero bake steps. Compare like inputs before attributing savings.

## Observations (2026-11-28, the coordinator's three ordinary packages; recorded by Orga reshape from their logs and Codex's review)

| Package | Landed | Branches | Attempts | Restart chosen (bake/stale.py) | Pre-gate | Release (bake, verify, push) | Post-gate |
|---|---|---|---|---|---|---|---|
| s1128f | c86f1db46 | 4 (mapedit/fornost-west, fix/b5-held-sides, fix/arrows-a009-stale, feat/391-package-status) | 1 | from read: found.json, land_hand, layout_hand, code:census | 92 s | 2797 s | 183 s |
| s1128g | c52366bde | 3 (fix/b1-shell-sides, fix/b5-shown-walls, mapedit/house-pads-stood) | 2: the gate failed on an untracked `.uid` 87 s in, before any bake; fixed on the branch, `--resume` | from read: found.json, layout_hand, code:census, code:edges | 126 s | 2536 s | 180 s |
| s1128h | 87ffdbec9 | 1 (feat/fornost-icons) | 1 | from read: found.json, gems_hand, imported_pieces, code:census | 95 s | 2469 s | 202 s |

- s1128g is the one live retry: one bake across both attempts (land.attempt-1.log:11, land.log:213), the publish step found nothing to
  send, found was left alone on the resume. It is a pre-bake test-only failure, not a zero-bake recovery after a completed bake or a
  store timeout: those stay fixture cases (Codex, 19:28).
- All three restarted from read: each package changed found.json and a hand layer. No disagreement with the planner was seen.
- Found by the review on the way (fixed on branches): a pid invisible from a sandbox read as INTERRUPTED (fix/package-status-unknown),
  the planner taking a snapshot without ctx.pkl and an overwritten preflight log cited (same branch), all of bake.snapshots outside
  the code keys (same branch), a moved main bringing a bake input after the plan (fix/land-moved-input), publishing a world that
  never passed verify (FIX.686, fix/publish-needs-verify).

## Handoff / resume

Coordinator selects the first normal package and records three observations before handing off the skill ticket.

## Closing reason 2026-12-31

The three observations of the pilot are recorded; the follow-up FEAT.392 is done.

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
