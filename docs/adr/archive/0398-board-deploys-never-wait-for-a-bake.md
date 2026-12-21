# 0398 — Board deploys never wait for a bake
Status: superseded by 0512
Date: 2026-12-16   Decided by: the user (direction), Claude (the steps)
Tags: process, tooling, landing   Tickets: FEAT.645, FEAT.646, FIX.1189

## Evidence

The user, 2026-12-16: "Can we probably MOVE the tool out to its own repo, we cannot wait 150 minutes until some bake
finishes, this can and must be deployed within minutes".

Then: "Right now the board seems to be a collection of less important issues, which should be resolved by coordinator,
not me. Only if coordinator figures there is a real issue, he should put it up on the issues board." And: "I click and
click on the same kind of issues, like Acknowledge - what for, if I can do nothing?"

Found the same day: the board service ran from the coordinator's work checkout, and every job the coordinator started
with `tools/job.sh` (a bake package and three landings at the time) lived in the service's cgroup. A service restart
would have killed the bake, and a new board version could only reach that checkout between packages.

## Decision

1. A detached job leaves its starter's cgroup: `tools/lib/detach.sh` runs it in its own systemd user scope where the
   user manager lingers, so restarting the board service, or any starter, never stops it.
2. The board service runs from the coordinator's checkout, a locked worktree pinned to main that no session or
   landing works in; `tools/status.py service install --root=CHECKOUT` and `tools/status.py coordinator enable
   --root=CHECKOUT` name the same folder (the user, 2026-12-16: "use the board from the coordinator checkout").
   Deploying the board is: move that checkout to main, `tools/status.py service restart`. No bake or landing has to
   end first.
3. The operations tools and the board stay on main for now; moving them to their own branch or repository (FEAT.645)
   waits (the user, 2026-12-16: "The tool may be moved later").
4. The user's Issues list shows only what the coordinator raises; reconciliation findings go to the coordinator, and the
   user's page has no Acknowledge button for items the user cannot act on (FEAT.646).
5. A branch that a ticket record names lands only with a `Fixes:` or `Root:` trailer; hand-over and landing refuse it
   otherwise (FIX.1189: PERF.112, PERF.117, PERF.98, PERF.105 and FIX.1166 landed without one on 2026-12-15/16 and
   stayed at stage gate).

## Why

Board fixes answer the user's daily work and must reach the page in minutes. The bake is the slowest job in the
project; tying a page deploy to it, or letting a page restart kill it, makes both worse.

## Consequences

Jobs started before this change stay in the old service cgroup until they end; restart the service only after them.
On a machine without a lingering user manager, jobs keep the plain session detach.

## Sources

docs/manual/status-board.md#persistent-service-and-coordinator; tools/lib/detach.sh; tools/status_dispatch.py.
