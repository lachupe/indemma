---
id: "FIX.788"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.788 — store.sh push says done when the world pack never reached the store: verify origin holds what was sent
## Goal and scope

At 2026-12-02 00:41 `tools/store.sh push --take-mine --only=world` ran in a landing (package door775, release step 11)
while arch's disk was full. It exited 0, the landing printed "done in 58 s", and data/store.json was written naming
the world pack world-9656cce3 at commit 24930864, a commit the store repository on GitHub never received. Every store
check failed after (handover_check refuses every branch). Evidence: <storage>/packages/door775/land.log lines 58-60
and 222; the push's own step log was overwritten by a later release.

The source: push() wrote the record as soon as `git push` returned 0; nothing asked GitHub whether it holds what was
sent. Owned: tools/store_check.py (push, verify_sent, origin_head), tests/test_store_check.py.

## Acceptance

- A push says done, and writes data/store.json, only after GitHub itself (ls-remote) shows the world branch at the
  world commit just sent and the store branch at the checkout's HEAD, and every pack's manifest is in the commit that
  carries it.
- Otherwise it stops loudly (exit 1) with what is missing and "data/store.json was NOT written"; a second push with
  git working goes through.
- The store itself is not touched here: the next landing (ledge778c) pushes a fresh world pack.

## Validation

tests/test_store_check.py: test_a_world_push_that_never_reached_github_stops_before_the_record and
test_a_store_branch_push_that_never_reached_github_stops_before_the_record (a `git push` that says it worked and sends
nothing); both fail without verify_sent(). tests/test_store_pack_push.py; quick_gate.

## Decisions and evidence

- Coordinator, 2026-12-02 (the user away, stabilization): fix at the source, push verifies origin before done, with a
  rule test simulating a failed push or a full disk; do not touch the store.

## Handoff / resume

Updated: 2026-12-02
Commit: branch fix/store-push-verify
Implemented: verify_sent() before write_record() in push(); origin_head() asks GitHub
Validation: 144 store tests pass on the test machine; the two new ones fail without the check
Next action: land
Blockers / unverified: the exact way the 00:41 push lost the world commit is not known (its log is gone); the check
  covers any way: a record now needs GitHub to hold what it names
Closed/marked by the wide round 2026-12-03: landed 24eee2bc2 (store push says done only once GitHub holds what it sent); store_check.py verify_sent() :1532; no test drives it, tool-only: a reviewer may close it under ADR 0222. Status needs-verification.

