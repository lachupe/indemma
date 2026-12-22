---
id: "FIX.427"
kind: "fix"
status: "done"
priority: "P2"
area: "tools/landing"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.427 — A detached job inherits its starter's locks: land.sh's queue lock held by the background import (40 min deadlock)
## Goal and scope

2026-11-09: land.sh holds the landing-queue lock on fd 9. tools/sync_checkout.sh --background, called from it, started the Godot
import detached (`setsid nohup bash -c 'flock .godot/import.lock tools/godot_slot.sh --exclusive ... --import'`), and the
child inherited fd 9. After land.sh exited, the import still held the queue lock while it waited on the package slot, and the
next package waited on the queue lock: a 40 min deadlock, which the user had to kill. land_package.sh's next package and
thermal_log.sh's loop were started the same way.

Fix at the source: tools/lib/detach.sh `detach CMD...` is the one way tools/ starts a detached job. It closes every
descriptor above 2 in the child before CMD runs. sync_checkout.sh, land_package.sh and thermal_log.sh use it.

## Acceptance

- A job started by detach does not hold a flock its starter held.
- No setsid/nohup in tools/*.sh outside the helper, except headless_gpu_run.sh (a foreground process group it waits on)
  and verifier.sh (closes its lock with 8>&- and waits).

## Validation

tests/test_detach.py: a real flock on fd 9, held by the starter, is free while the detached job still runs; it fails with the old
`setsid nohup` form (checked by hand). The forbid check covers tools/*.sh.

## Decisions and evidence

The coordinator's ask, 2026-11-09 evening, after the deadlock.

## Handoff / resume

Updated: 2026-11-09 CET
Commit: fix/land-import-lock
Implemented: tools/lib/detach.sh; sync_checkout.sh, land_package.sh, thermal_log.sh use it; tests/test_detach.py
Validation: test_detach (2 checks) passes, and fails against the old form
Next action: land
Blockers / unverified: not run inside a real landing yet
