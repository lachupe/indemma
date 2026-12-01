---
id: "FIX.705"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: c73f4a434 (2026-11-29) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.705 — Landing: tools/land_package.sh dropped Bree in s1129a on a docs/adr/INDEX.md conflict that tools/adr_index.py merge resolves; the runner's copy of the script predated the merge hook
## Goal and scope

Package s1129a (2026-11-29 03:22, arch) dropped `feat/bree-hill-1129` with "DROPPED feat/bree-hill-1129: conflicts in
docs/adr/INDEX.md"; Bree landed only later (s1129e). The merge step that should resolve this conflict exists:
`tools/land_package.sh` step 2 (the `docs/adr/INDEX.md)` case, about line 190) calls `python3 tools/adr_index.py merge`,
landed in 4039230cb (2026-11-28 20:49, on main from s1128l). Owned paths: tools/land_package.sh (where it runs from, how
it reports a drop), tools/adr_index.py (its message in the package log).

Findings (laptop, offline replay):
- Replaying the merge on the package's base 04595dd20 + fix/one-dressing-complex (78472aa75), then the Bree branch:
  - at 3533f734c (03:21:50, "Bree ADR renumbered 0166 -> 0167"): INDEX.md conflicts and `adr_index.py merge` resolves it
    (exit 0, "merged");
  - at daa3230cd (03:04, ADR 0166 on both sides, a real number clash with BM's Gabil Felak ADR): `adr_index.py merge`
    refuses, "ADR 0166 changed on both sides" (exit 1), which by design is a drop.
- The package's `merge.log` (arch `storage/packages/s1129a/merge.log`, 195 bytes) holds only git's own four lines; no
  `adr_index:` line at all, though the hook appends its stdout and stderr there. So the hook did not run.
- The package job ran `tools/land_package.sh` from the coordinator's checkout (`pkg-s1129a.job`: relative
  `tools/land_package.sh`; `here` is the script's own folder). Arch's main Indemma checkout stands at 13e03a462
  (2026-11-28 19:34), 373 commits behind main, before the hook: its land_package.sh has no `adr_index` line, so the
  INDEX.md conflict fell to the generic `*)` case (not a task view, still has markers) and dropped the branch.

The class: a landing runs whatever copy of the landing scripts sits in the checkout it was started from, not main's.
Any fix to the landing tools (merge hooks, gates, verify rules) silently does not apply until that checkout is synced.

## Acceptance

- `tools/land_package.sh` (and `tools/land.sh`) never run a copy older than origin/main's: after its fetch it compares its
  own tools/ files with origin/main's and re-executes main's version (or refuses with a one-line reason). One rule for both
  scripts, with a test that a stale copy is caught.
- A drop names its reason: for INDEX.md, the `adr_index:` message (e.g. "ADR 0166 changed on both sides") goes into
  steps.log beside "DROPPED", so a number clash reads as a clash and a missing hook cannot pass unseen.

## Validation

Unit/shell test: a scratch repo whose running land_package.sh is older than origin/main's is re-executed or refused. Replay
of s1129a's merge (base 04595dd20 + 78472aa75 + 3533f734c) merges both branches. quick_gate; the next package.

## Decisions and evidence

Laptop, 2026-11-29 (L-JOB tickets-1129 from mume-19). Evidence: arch `storage/packages/s1129a/{steps,merge}.log`,
`storage/jobs/pkg-s1129a.job`. Unverified: the exact Bree tip the package fetched (daa3230cd or 3533f734c, pushed within the
same minute); with the stale script both drop, with main's script only daa3230cd drops.

## Handoff / resume

Updated: 2026-11-29 CET
Commit: none (ticket only)
Implemented: nothing
Validation: offline replay above
Next action: make the landing scripts run main's copy (re-exec after fetch), and log the drop reason
Blockers / unverified: see above
