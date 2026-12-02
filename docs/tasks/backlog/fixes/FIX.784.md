---
id: "FIX.784"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Release build"
---

# FIX.784 — Launcher hardening: base 404 offline, one read deadline, failed writes, the spare key (review 2026-12-01 F10-F12, F15)
## Goal and scope

From the Fable launcher review of 2026-12-01 (main d7d62d8a6), findings file ~/mume/storage/launcher-review-1201/findings.md (F-numbers there; each was
checked against the code by the reviewer, F1, F2 and F6 also by the Release build session).

- F10 (LOW): a 404 base manifest or a missing signature (mid-publish) gives the failure screen, not the offline start.
  Publish as a draft, the signature last, then make it the release (plan-updates-service.md pins the tag).
- F11 (LOW): the 5 s answer limit is per redirect hop and does not bound a manifest's body: minutes before Play.
- F12 (LOW, unverified on the engine): a failed write may go unseen; AtomicFile may rename a short .tmp.
- F15 (LOW, design): the spare key's private half sits unencrypted beside the signing key in keep/release-signing/.
- The review's test gaps: no TLS test, the https-to-http refusal only as a pure function, no stalled body, no
  end-to-end check that build.sh's openssl signature verifies in the GDScript verify.

## Acceptance

- With a whole install, a 404 base or a missing signature is "unreachable" (READY offline); a present wrong
  signature stays a failure.
- One deadline per manifest read.
- A failed write is seen; AtomicFile never renames a short file into place.
- The spare key decided (question below).

## Validation

tests/launcher_http_smoke.gd (a stalled body, the redirect refusal through _request), tests/test_release_sign.py
(openssl sign, GDScript verify). Quick gate.

## Decisions and evidence

none yet

## Handoff / resume

Updated: 2026-12-01 23:30 CET
Commit: branch fix/launcher-mediums (stacked on fix/launcher-hardening, FIX.781)
Implemented: F10 (a base 404 or a missing signature with a whole install is unreachable: READY offline), F11 (one deadline per read, the body of a manifest included)
Validation: launcher_install_smoke 143 checks, launcher_run_smoke 59, launcher_http_smoke 27, all passed; quick gate in the hand-over
Next action: F12 (check Godot 4.7.2's FileAccess write errors), F15 waits on the user's answer
Blockers / unverified: F12 unverified on the engine

## Question for the user

Both private signing keys sit unencrypted in one folder (keep/release-signing/), so whoever reads it holds every key the launchers trust and switching to the spare gains nothing. Recommended: delete the spare's private half from arch and keep it only on your offline copy (after you confirm that copy reads). Do that?
