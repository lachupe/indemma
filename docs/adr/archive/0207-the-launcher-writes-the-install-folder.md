# 0207 — The launcher writes the install folder; its manifests are signed
Status: superseded by 0468
Date: 2026-12-01   Decided by: the user (a player downloads only the launcher; "Sign it"), the rest the workers' (reversible)
Tags: release, architecture, security   Tickets: FEAT.424, FEAT.425

## The user's words
> (2026-11-30, as recorded in FEAT.424) a player downloads only the launcher. It reads the manifest, takes the engine
> and the packs from the base release on the game repository's GitHub Releases, the changed files from the R2 delta,
> checks every sha256 and swaps the packs in at once; it updates itself when the manifest names a newer launcher.

> (2026-12-01, on the review's finding that nothing authenticates the manifest) Sign it

> (2026-12-01) Got to be able to revert, if 5th pack file fails download

> (2026-12-01, on the signature scheme) Ok, lets go with RSA

> (2026-12-01) Btw, the launcher should start without updates server being available!

## Context
ADR 0179 kept the installed game read-only: updates in `user://packs/`, a new engine a new download. The launcher
(FEAT.424) replaces the engine and the launcher itself, so it must write the folder it runs from; a player who
downloads only the launcher has nothing else. The review of slices 1 and 2 (2026-12-01) found that every sum the
launcher checks came from a manifest fetched from the same hosts, and that a delta that does not answer could move an
install back to the base.

## Decision
- **One root.** The launcher installs into the folder of its executable (the install root), never `user://packs/`:
  the base's and the delta's files go to `<root>/` and `<root>/packs/`, and `<root>/packs/manifest.json` is the merged
  release PackLoader reads. No `<root>/mume3d/` subfolder (the workers' decision, 2026-12-01: with the launcher
  touching only files its manifest, its journal or its own folders name, a foreign file in the folder is safe; a
  subfolder would change the layout PackLoader reads. Revisit with the per-platform archive, FEAT.425).
- **Own folders only.** `.update/` (parts named by their sum, staged files, the switch's journal, the lock) and
  `.previous/` (the release before the last switch) are the launcher's; it deletes nothing else but files the
  installed manifest or the journal names. A manifest path that is absolute, holds `..`, a backslash or a drive
  colon, or starts with `.update`/`.previous` is refused.
- **Signed manifests.** The base and the delta manifest carry a detached signature (`manifest.json.sig`, RSA PKCS#1
  v1.5 over SHA-256, `tools/release/sign.py`); the public key is compiled into launcher.pck, the private key lives in
  keep/ on the machine that builds releases and never in a repository (the build refuses a key path inside one).
  Unsigned or badly signed is refused before anything is planned. **The launcher trusts a list of public keys** (the
  user, 2026-12-01, through the coordinator: change the key without being stuck): the signing key and a spare, both
  RSA-3072 with SHA-256 PKCS#1 v1.5 (the user: "Ok, lets go with RSA"; EC brings no gain here and Godot has no
  Ed25519); a manifest is good when any trusted key verifies it.
  The spare's private half is NOT on arch: the user keeps both keys in a password storage and the spare's file was
  deleted from keep/ on 2026-12-01 (the launcher review's F15: a spare beside the signing key protects nothing; the
  user: "Ok, both keys saved in a password storage"). Its fingerprints are in keep/release-signing/spare-fingerprints.txt. **Rotation:** when a key must be
  retired, sign with the spare and ship a launcher whose list drops the old key and adds a new spare. Sources are https or a folder; a redirect from
  https to http is refused.
- **Never backwards by accident.** A delta that cannot be read (as opposed to one that is not there, a 404) while a
  delta is installed fails the check (Retry / Offline start); the install stays.
- **Go back.** The files a switch replaces or drops are kept in `.previous/` until the game has started on the new
  release (PackLoader marks it); while they are there the launcher offers "Go back to <release>", and the release gone
  back from is held until a newer one is published. A failed download already switches nothing.
- **Update automatically** is a checkbox (the user, 2026-12-01: "Automatic updating should be togglable. right away
  on start"), on by default (the coordinator's call); off, a checked update is offered and downloaded only on a click.
  The setting is the launcher's own file beside the install (`launcher-settings.cfg`), kept across updates.
- **One automatic retry** of a broken download, after a short wait; then the launcher waits for a click (no endless
  retry: an offline player sees it at once).

## Why
A player downloads only the launcher, so its folder must be writable anyway (it receives the engine); one root means
one manifest, one atomic switch and no question of which copy wins. Without a signature, whoever can write either
host ships an executable to every player at the next start; it is cheap now and hard once players have launchers.

## Consequences
- Narrows ADR 0179 for launcher installs: the install is written by the launcher, and a new engine arrives through
  it. `user://packs/` stays for hand-placed updates (R7). macOS is open (a signed `.app` must not be written; FEAT.426).
- A lost or leaked private key means a new key pair and every launcher replaced by hand.
- Windows behaviour (renaming the running launcher and pack, sharing modes) is to be checked on Windows (its own ticket).
- **The launcher starts without the update server** (the user, 2026-12-01). The update check gives a host 5 s to
  connect and begin its answer (`LauncherHttpSource.ANSWER_MS`; a download in progress keeps its 30 s idle limit).
  When the base or the delta cannot be read (no DNS, no connection, no answer, a server error; a 404 delta is "no
  delta") and a whole install is there, the launcher is READY on the installed release at once ("Update server not
  reachable - playing <release>", Play, a one-click "Check again"): no automatic retry, no failure screen, whether
  updates are automatic or not. "Never backwards" holds: nothing is fetched or switched then, not even a newer base
  while its delta does not answer. With nothing installed, and for a download that breaks mid-way, the one automatic
  retry and Retry stay.
- **No older release, signed or not** (the launcher review 2026-12-01, `storage/launcher-review-1201/findings.md` F1;
  the user, 20:50: "Fix launcher right now"). Every published manifest carries a signed `serial` (a whole number that
  only grows: packer.py's build time in seconds, or `--serial`; merge.py takes the highest input's) and its `kind`
  (`base` or `delta`). The installed manifest keeps `newest`, the highest serial the install ever took; Go back keeps it.
  A remote release whose serial is below it is not installed: the launcher stays on the installed release and says so
  (a replay of an older signed release, an older delta of the same base, or the base alone while a newer delta is
  installed and the delta host answers 404). A base of kind delta is refused, a delta of kind base ignored. A new
  delta must be published with a higher serial than the base; a new base retires the delta (its serial is higher).
- **A switch that cannot finish is undone** (F2): when a move, a move aside, a removal or the manifest write fails
  (on Windows a file the running game or a virus scan holds), the journal's done steps are renamed back last first and
  the journal deleted: the install is whole on the release it was (Offline start and Go back work), the verified files
  wait in `.update/` for Retry. Only when a step cannot be put back does the journal stay for the next start.
- **File names** (F14): a manifest's file may not end a piece in a dot or space, name `.update*` or `.previous` in any
  case, nor the launcher's own `launcher.cfg`, `launcher-settings.cfg`, `packs/manifest.json`.
- **Not under a running game** (F3): the game writes `.game-running` (its process id and executable name) beside the
  install while it runs; no switch and no Go back runs while that process lives under that name ("close the game,
  then Retry"). A mark left by a crash does not count. The lock likewise counts only while a launcher holds it (F4).
- **Go back lasts until the game has run 3 minutes on the new release** (F6; was: until its packs loaded), so a
  release that crashes at login or draws a broken world can still be gone back from.
- **Unticking "Update automatically" holds an automatic update back at once** (F7): no further file, no switch; the
  update is then offered (AVAILABLE). With it off, nothing is switched without a click, a removal alone included (F8).
  An up-to-date start writes nothing (F9).
- **A base without its manifest or its signature, a whole install there, is "not reachable"** (F10): mid-publish
  the player plays the install; a present but wrong signature stays a failure. Publish the signature with the
  manifest (draft first, signature last, then the release). One deadline covers a manifest read: every redirect hop
  and its body (F11).
- Off Windows the launcher runs `sync` before the manifest names the switched files (F5). On Windows (no sync) the
  switched files are listed in `.update/unproven.json` and hashed once at the next start; one that does not match is
  fetched again. AtomicFile renames a file into place only when it holds every byte written (F12).

## Sources
FEAT.424 (Decisions, slice 3); the review `storage/reviews/2026-12-01/launcher.md` (findings 1-14); ADR 0177, 0179,
0193, 0199; `src/runtime/launcher/`, `tools/release/sign.py`, `tools/release/merge.py`.
