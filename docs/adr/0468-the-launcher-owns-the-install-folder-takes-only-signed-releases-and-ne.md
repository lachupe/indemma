# 0468 — The launcher owns the install folder, takes only signed releases and never goes backwards by accident
Status: accepted
Date: 2026-12-21   Decided by: the user (0207: "a player downloads only the launcher", the signature and the calls quoted there);
the workers (its other details, reversible); 0179 was the default the user was told of
Tags: release, launcher, architecture, security   Tickets: FEAT.418, FEAT.424, FEAT.425

Note: Accepted (merges two accepted decisions; no new rule).

## Evidence
- 2026-11-30: a player downloads only the launcher; it checks every sha256, swaps the packs in at once and updates itself.
- 2026-12-01: "Sign it"; "Ok, lets go with RSA"; "Got to be able to revert, if 5th pack file fails download"; "Btw, the launcher
  should start without updates server being available!"; "Automatic updating should be togglable. right away on start". (0207)

## Decision
**The folder** (from 0207)
1. The launcher installs into the folder of its executable, the install root, never into `user://packs/`: files in `<root>/` and
   `<root>/packs/`, the merged release in `<root>/packs/manifest.json`. There is no `<root>/mume3d/` subfolder. macOS: ADR 0474.
2. Its own folders are `.update/` (parts, staged files, the journal, the lock) and `.previous/` (the release before the last
   switch). It deletes nothing else but files the installed manifest or the journal names.
3. A manifest path is refused when it is absolute, holds `..`, a backslash or a drive colon, starts with
   `.update`/`.previous` in any case, ends a piece in a dot or space, or names `launcher.cfg`, `launcher-settings.cfg` or
   `packs/manifest.json`.

**Signatures** (from 0207)
4. The base and delta manifests carry a detached `manifest.json.sig`: RSA-3072, PKCS#1 v1.5 over SHA-256 (`tools/release/sign.py`).
   Unsigned or badly signed is refused before anything is planned. Sources are https or a folder; a redirect from
   https to http is refused.
5. The launcher trusts a list of public keys compiled into launcher.pck: the signing key and a spare. Any one verifies a
   manifest. The private key lives in `keep/` on the machine that builds releases, never in a repository (the build refuses a key path
   inside one). The spare's private half is not on that machine: the user keeps both keys in a password storage. Fingerprints:
   `keep/release-signing/spare-fingerprints.txt`.
6. Rotation: sign with the spare and ship a launcher whose list drops the old key and adds a new spare.
7. Every manifest carries a signed `serial` that only grows (the packer's build time in seconds, or `--serial`) and its `kind`.
   The installed manifest keeps `newest`, the highest serial ever taken; Go back keeps it. A release below it is not
   installed: the launcher stays and says so. A base of kind delta is refused, a delta of kind base ignored. A new delta
   has a higher serial than the base; a new base retires the delta.

**Without a server** (from 0207)
8. A host has 5 s to connect and begin its answer (`LauncherHttpSource.ANSWER_MS`); a download in progress has a 30 s idle
   limit. One deadline covers a manifest read, every redirect hop and its body.
9. When the base or the delta cannot be read and a whole install is there, the launcher is READY on it at once ("Update server not
   reachable - playing <release>", Play, "Check again"), whether updates are automatic or not: no retry, no failure screen, nothing
   fetched or switched, not even a newer base while its delta does not answer. A 404 delta is "no delta". A base without its manifest or
   signature is "not reachable"; a present but wrong signature is a failure.
10. With nothing installed, and for a download that breaks mid-way: one automatic retry after a short wait, then a click.
11. Publish the signature with the manifest: draft first, signature last, then the release.

**Switching** (from 0207)
12. Every file's sha256 is checked before the switch. A failed download switches nothing. A switch that cannot finish is undone last step
    first and the journal deleted; the verified files wait in `.update/` for Retry. Only when a step cannot be put back does the journal
    stay for the next start.
13. The game writes `.game-running` (process id, executable name) while it runs. No switch and no Go back runs while that
    process lives under that name. A mark left by a crash does not count; the lock counts only while a launcher holds it.
14. **Go back**: replaced or dropped files stay in `.previous/` until the game has run 3 minutes on the new release. While they are
    there the launcher offers "Go back to <release>"; the release gone back from is held until a newer one is published.
15. "Update automatically" is a checkbox, on by default, kept in `launcher-settings.cfg` across updates. Unticking it holds an
    update back at once: no further file, no switch. Off, a checked update is offered; nothing is downloaded or
    switched without a click, a removal included.
    An up-to-date start writes nothing.
16. Off Windows, `sync` runs before the manifest names the switched files. On Windows they are listed in
    `.update/unproven.json` and hashed once at the next start; a mismatch is fetched again. AtomicFile renames a file into
    place only when it holds every byte written.

**The game's side** (from 0179)
17. A release ships its packs in `packs/` beside the executable and its code pack as `<executable>.pck`. The game never writes
    the installed release's packs. `user://packs/` stays for hand-placed updates (0207).
18. At start PackLoader reads both manifests and takes, pack by pack, the user copy when it exists, its format is accepted by the
    code and its size matches. It loads code, playdata, world, then assets, and writes one start-log line naming them. No
    manifest (a repo checkout) means it does nothing.

## Why
A player downloads only the launcher, so its folder must be writable; one root means one manifest and one atomic switch. Without
a signature, whoever can write either host ships an executable to every player at the next start.

## Consequences
- A lost or leaked key means a new pair and every launcher replaced by hand, unless the spare still signs.
- A delta's packs are rebuilt in `.update/`: [0221](0221-a-delta-carries-each-changed-pack-as-unpacking-instructions-the-launch.md).
- Open: Windows behaviour (renaming the running launcher and pack, sharing modes) is checked on Windows. (from 0207)

## Replaces
- 0179: carried in 17, 18. Dropped: "a later updater writes only to `user://packs/`" and "a new engine means downloading the game
  again" (0207: the launcher writes its install and brings the engine); "the updater is later work" (built).
- 0207: carried in 1-17. Merged with its later Consequences, which overrule its first text: Go back lasts 3 minutes of play (not
  "until the packs loaded"); an unreachable server is READY (not a failed check). Dropped: merge.py's highest serial
  (merge.py was deleted by 0284); the review's finding numbers.

## Sources
ADRs 0179, 0207; FEAT.424; `src/runtime/launcher/`, `src/runtime/core/pack_loader.gd`, `tools/release/sign.py`; docs/manual/releasing.md.
