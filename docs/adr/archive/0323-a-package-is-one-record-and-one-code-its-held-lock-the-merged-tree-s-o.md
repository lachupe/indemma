# 0323 — A package is one record and one code: its held lock, the merged tree's own tools, phases resumed where they stopped
Status: superseded by 0517
Date: 2026-12-11   Decided by: the user via the coordinator
Tags: landing, process, tooling   Tickets: FIX.1074

## The user's words
> "Every step is SINGLE, every step is RESUMABLE (...) This is a MUST"; "it is NOT HAPPENING IN TWO PLACES"; "Steps start clean from
> clean inputs"

The coordinator, 2026-12-11 (the user wants the faults fixed): "Tool faults from pkg26 (7 tool runs). The user wants them fixed."

## Context
pkg26 (PERF.91, bake modules moved into folders) took seven runs of `tools/land_package.sh`, and the coordinator landed it by hand.
The faults:
1. The copy of land_package.sh that was started (the shared checkout's, main's) ran every step, also after the merge, over the merged
   tree. Its in-line `python3 -m bake.count_bands` named a module PERF.91 had moved: the band line was empty and the found step
   failed with 0 flagged entries.
2. `godot_slot.sh --package-status` said no package ran while pkg26 ran. Its record, `godot-slots/package` (pid, start time, name),
   was judged by the pid and deleted by any reader that could not see that pid. A session in its own pid namespace (Codex's sandbox)
   sees no pid of the host: one `--package-status` from there deleted the live package's record, and every check went blind.
3. The preflight's side probe runs this code's side stage on the kept release's world. PERF.91 adds a bake output the side stage
   reads (shell_rooms.json); the kept world predates it, and the probe failed on a missing file, not on a side rule. The coordinator
   held it by hand with `--sides-probe=warn`.
4. `land.sh --after-package` waited once and exited 2 when the next package started as one ended (nb2, nb2d).
5. Each `--resume` ran merge, sync, specs, found and the preflight again (about 20 min), also when the failure was in the preflight.

## Decision
- **Which code runs a package.** The copy that is started fetches, merges and records the attempt. From the moment the merge exists, the
  landing worktree's own `tools/land_package.sh` goes on (`exec ... --continue NAME`: the same process, its locks and its package
  mark). Every later step, and every module it names, is the merged tree's. tests/test_land_package.py moves the module the tool
  names on a made-up branch and lands it.
- **What a package is.** One record: `godot-slots/package.live`, locked by `godot_slot.sh --package` for the package's whole run (the
  lock is not handed to the package's command, so nothing it leaves behind keeps it live); `godot-slots/package` beside it only names
  it. A package is live while that lock is held, whoever asks and from wherever; no reader judges it by a pid, and no reader removes
  it. `--package-status`, `--package-wait`, the slot rules, job.sh's queue and `tools/package_status.py` all read that lock.
- **The side probe's layout rule.** Before the side stage runs, the probe compares this code's bake outputs (`manifest.OUTPUTS`, but
  manifest.json and the check-only files) with the outputs the kept world's record holds, and the edge table's schema with this
  code's. Any difference is its own outcome, `sides: LAYOUT CHANGED: the kept world predates X; the side rules run in the bake`: the
  preflight passes and says so on its last line. No override is needed for it; `--sides-probe=warn:REASON` stays for reds that are
  not layout (new rooms, a frame whose land comes with the package).
- **--after-package waits its own time.** `land.sh --after-package=MIN` waits until MIN minutes from its start have passed. A package
  that starts as another ends, or while it waits in the landing queue, is another reason to wait: it leaves the queue to that
  package and takes its place again after.
- **Resume at the first phase not done.** The phases after the merge (sync, specs, found, preflight, props, bands, land) are each
  recorded in `<storage>/packages/NAME/phases` when done. `--resume` starts at the first phase not done. When the resume's merge
  brings new commits (a fix branch), the inputs changed and every phase after the merge runs again; a phase that was done looks only
  at the new commits, one that was not at the whole package. A branch dropped for a gate red clears the record.

## Why
The user's rules: one step in one place, every step resumable, steps start clean from clean inputs. Each fault cost a run of 10-40
minutes; pkg26 needed seven.

## Consequences
Refines 0241 (the side probe: the edge-schema NOT RUN is now the layout outcome) and FEAT.326's resume. A package's mark written by an
older copy of godot_slot.sh (no lock) is not seen by the new readers: land the change between packages. The same pid-judged clean-up
stands in the slot charges, the slot queue's tickets and job.sh's queue entries (a reader in another pid namespace deletes live ones):
a follow-up ticket.

## Sources
FIX.1074; the coordinator's notes, 2026-12-11; `<storage>/packages/pkg26bake/steps.log`.
