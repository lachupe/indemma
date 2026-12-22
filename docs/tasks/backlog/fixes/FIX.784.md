---
id: "FIX.784"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0e49b9910 2026-12-01"
closed: "2026-12-12"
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

Updated: 2026-12-01 21:15 CET
Commit: branch fix/launcher-mediums (stacked on fix/launcher-hardening, FIX.781)
Implemented: F10 (a base 404 or a missing signature with a whole install is unreachable: READY offline), F11 (one deadline per read, the body of a manifest included); on fix/launcher-leftovers F12 (store_buffer's result checked; AtomicFile renames only a file of every byte) and F15 (the spare's private half deleted, see Answer)
Validation: launcher_install_smoke 143 checks, launcher_run_smoke 59, launcher_http_smoke 27, all passed; quick gate in the hand-over
Next action: none (F12 and F15 done on fix/launcher-leftovers)
Blockers / unverified: F12: Godot refuses to open a device file, so a full disk could not be simulated without root; the fix checks store_buffer's result and the written size, right whichever way the engine reports it

## Answer 2026-12-01

The user, 21:25 (through the Coordinator), then confirmed here: "Ok, both keys saved in a password storage"; "Delete
it". The spare's private file was deleted from keep/release-signing/ at 21:29 after its fingerprints were recorded in
keep/release-signing/spare-fingerprints.txt (private file sha256 8875fe72..., public key DER sha256 790197a9...; both
built-in public keys match the files). The main key signs and the launcher's own verify accepts it (checked 21:26).
F15 done.

## Try this (the user)

Landed (see `landed:`); recorded 2026-12-02 by the Release build session from the branches on main.

- Launcher: with the update server unreachable and a whole install, the game starts offline.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: landed 0e49b9910 (commit 0e49b99108 FIX.782/784); F15 spare key deleted and recorded.
