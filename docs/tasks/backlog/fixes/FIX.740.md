---
id: "FIX.740"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "282cc6ef5640 2026-12-03"
proven: "af322a2076bc 2026-12-03 test_landing.py"
closed: "2026-12-03"
---

# FIX.740 — land.sh leaves the user checkout behind quietly when its fast-forward is refused (an untracked file in the way)
## Goal and scope

After a landing, tools/land.sh fast-forwards the user's shared checkout (AGENTS.md principle 6) in step 5, after the push
(tools/land.sh ~612-622). When `git merge --ff-only origin/main` is refused, it prints one note, "the shared
checkout's main could not fast-forward (local changes in the way?); left as it was", hides git's own message
(`2>/dev/null`), and the landing still ends "landed ...". So the user's checkout silently stays behind, and every
later landing repeats the same quiet line.

Seen 2026-11-30 (the Laptop Coordinator's landings on arch):
- First: the dialogs landing, a960c63ed at 16:06 (storage/tmp/land-chain-1129.log.dialogs). The Codex dialogs review
  left docs/reviews/mume3d-dialogs-ux-review.pdf untracked in the shared checkout at 12:56; bde6331fd then committed
  the same file, so the fast-forward refused ("untracked working tree files would be overwritten").
- Again: the zones landing, 401437f40 at 16:11 (land-chain-1129.log.zones).
- Found by hand when the zones pack was missing from the user's checkout: 10 commits behind. The untracked PDF was
  byte-identical to the committed one; it was moved to storage/tmp/sync-aside/ and `tools/sync_checkout.sh
  --to=origin/main` finished.

Owned paths: tools/land.sh (step 5), tools/land_package.sh (the same step, if it has one), tools/sync_checkout.sh.

## Acceptance

- When the shared checkout cannot be brought to the landed commit, land.sh prints a RED line naming the cause:
  git's own message, so the files in the way show. The landing's last lines (the summary) say it: the checkout is
  at X, origin is at Y, and the command to finish by hand. The landing exits with a distinct non-zero code (the push
  happened, so it is not a refusal of the landing).
- The same holds for `tools/sync_checkout.sh` refusing (its "could not move ... NOT FINISHED" line): never a quiet
  note.
- Optional, the user's call: an untracked file byte-identical to the file being brought in is moved aside
  (storage/tmp/sync-aside/<date>/) and the fast-forward retried; anything else stays a red refusal.

## Validation

A python test of land.sh's step-5 decision on a scratch repository: an untracked file in the way, so the output holds
the red line and the summary, and the exit code is the new one. Then quick_gate.

## Decisions and evidence

- Filed by the Release build session at the coordinator's request (2026-11-30). Logs:
  storage/tmp/land-chain-1129.log.{dialogs,zones} on arch.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: branch fix/landing-tools-wide
Implemented: land.sh step 5 keeps git's own words when the shared checkout's fast-forward is refused and prints them
as `land.sh: RED:` lines; a failed sync_checkout.sh counts the same. After the summary: "RED: LANDED X on origin, but ...",
where the checkout and origin are, and the command to finish; exit 7 (6 is the disk floor). land_package.sh takes 7 as landed
(the package and its feed landing say the RED lines, never a resume). The optional move-aside of byte-identical files was not done.
Validation: tests/test_landing.py test_a_shared_checkout_that_cannot_follow_is_a_red_exit_7_naming_the_file.
Blockers / unverified: none
Next action: land (between packages)
