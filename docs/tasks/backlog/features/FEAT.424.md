---
id: "FEAT.424"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-09"
---

# FEAT.424 — Release launcher: picks the renderer and graphics preset on first start by test starts, then downloads and installs the packs and updates
## Goal and scope

Part of FEAT.418 (docs/current/plan-release-build-2026-11.md). The user, 2026-11-30: a launcher that tests which
graphics settings to start with (renderer, preset), and downloads and installs the data files and updates.

- **Form:** a small Godot pack (`launcher.pck`) run by the release's own executable (`--main-pack`), on the
  Compatibility (OpenGL) renderer so that it opens where Vulkan does not. No second toolchain; it can start the real
  game to test it.
- **Graphics check on the first start (and on demand):** start the game in a short test mode per candidate, Forward+,
  then Mobile, then Compatibility; the first that draws its frames within a time limit wins (a start that draws no
  frame, as FIX.730's, means "next candidate", never a hang); a short frame-time sample then picks the preset (low,
  medium, high). The choice is saved in the user folder and overridable in the launcher.
- **The data collection question** (FEAT.281's "Data collection program"), asked once per install in the launcher,
  not at the game's start (the user, 2026-11-30, after FIX.730): the launcher writes the answer to the same install.cfg
  ([share] asked/enabled) that FindsShare reads, and the game's start then never offers it; Game › Data collection
  program… stays.
- **Downloads and updates:** read the remote packs/manifest.json, compare with the installed one, download only the
  packs whose version changed, resume a broken download, check each pack's content sum, install by replacing the whole
  pack file (never a half-written pack), then start the game. The engine pack (executable and libraries) is replaced on
  the next start (on Windows the running file is renamed aside first).

## Acceptance

- A fresh machine with only the launcher installs the release from the remote manifest and starts it.
- A second release that changed one pack downloads that pack only.
- A renderer that hangs or crashes at start is skipped, and the saved choice starts the game directly next time.

## Validation

The packer's and pack loader's tests; a launcher smoke against a local manifest folder (no network); the laptop on
Wayland and X11; a Windows start.

## Decisions and evidence

- 2026-12-02, decided by the Release build session (technical, no taste): the brief moment when publish.py has put the
  new signature but not yet the new manifest is handled in the launcher: a manifest whose signature fails is fetched
  again with its signature once, after 3 s, before it is refused. No pointer file. A launcher.exe identical to
  indemma.exe (about 29 MB downloaded twice in a base install) becomes a later fix: a planned file whose sha another
  planned file has is copied, not fetched.

- 2026-11-30, the user: yes to a launcher with the graphics check and the downloads (this record). ADR with the
  first landing.
- 2026-11-30, the user: executables and the launcher on GitHub Releases, the data packs on Cloudflare R2. mume3d is a
  private repository until before the release, so the releases go to a public releases-only repository (FEAT.425).
  Later the same day (FEAT.425): the releases go on the game repository itself; so the base release is on the game
  repository's GitHub Releases, the delta on R2 (ADR 0199, 0207).
- 2026-11-30, the user confirmed: a player downloads only the launcher. It reads the manifest, takes the engine and
  the packs from the base release on the game repository's GitHub Releases, the changed files from the R2 delta,
  checks every sha256 and swaps the packs in at once; it updates itself when the manifest names a newer launcher.
- 2026-12-01, the worker's decision (reversible, slice 1): **the launcher installs into one root, the folder of the
  executable, and never writes user://packs/.** The base and the delta's packs both go to `<root>/packs/`, and
  `<root>/packs/manifest.json` becomes the merged release (base with the delta laid over, `base` naming the base), which
  is the install manifest PackLoader already reads beside the executable; PackLoader is unchanged but for skipping a
  `launcher` entry. Why: a player downloads only the launcher, so the install folder is the launcher's own and must be
  writable anyway (it receives the engine); one root means one manifest, one atomic switch and no question of which
  copy wins (PackLoader takes a user://packs copy over the install's whenever its format and size fit, even an older
  one). A launcher.pck run with `--main-pack` would also need the game's project name to find the game's user:// at
  all. This narrows ADR 0179 ("the install is never written", "a new engine is a new download") for launcher installs,
  as the user's 2026-11-30 words already do; user://packs stays for hand-placed updates (R7). macOS is open: a signed
  `.app` must not be written, so there the root will be a folder in the user's data, not the bundle (with FEAT.426).
- 2026-12-01, the worker's decision (slice 1): a delta is a manifest of the same schema with `"base": <base release>`,
  listing only the entries that differ from that base; a delta for another base is ignored and said. Sources name a
  file by its plain name (GitHub release assets and R2 keys are flat). The engine entry lists every file with its size
  and sha256 in `parts` (packer.py), so the launcher checks the libraries too.

- 2026-12-01, the worker's decisions (reversible, slice 2): **the sources are `launcher.cfg` beside the executable**
  (`[source] base`, `delta`: an http(s) address or a folder), written by build.sh from `RELEASE_REPOSITORY` and
  `RELEASE_DELTA_URL`, the one place the placeholder names live (`lachupe/indemma`; the finds Worker's `/release`) until
  FEAT.441 and FEAT.425 name them; the base is `https://github.com/<repository>/releases/latest/download`.
  launcher.pck is its own export (preset Launcher, custom feature `launcher`): its main scene, renderer
  (Compatibility) and user folder are feature overrides in project.godot, and PackLoader does nothing under that
  feature (the launcher reads the release's override.cfg too). **Release templates refuse `--main-pack`** (built
  without path overrides), so the launcher runs as `launcher.x86_64` / `launcher.exe`, a copy of the engine's
  executable that is an engine file (Godot loads the pck named as its executable), and the game as `indemma.x86_64`
  alone; on Windows `launcher.exe` needs no script, on Linux `launcher.sh` starts it. The engine's files are made
  executable when installed off Windows (the manifest carries no modes). The launcher's version is kept while the files inside its pack are the same. Offline start is
  offered on any failure when a whole install is there (not only when the remote is out of reach). The game starts as
  the engine's executable (which loads indemma.pck) and the launcher quits; a restarted launcher never restarts again in a row.
  **override.cfg is an engine file** (in the engine entry's files and parts, installed with the executable) and no
  longer names the release: PackLoader sets `application/config/version` from the installed manifest. Before, it was
  a loose file outside the manifest, so a launcher-installed game would have started without PackLoader.

- 2026-12-01, slice 3 (the hardening after the review `storage/reviews/2026-12-01/launcher.md`), ADR 0207:
  - The user: **"Sign it"**. The base and delta manifests carry a detached `manifest.json.sig` (RSA-3072, PKCS#1 v1.5
    over SHA-256, `tools/release/sign.py`; Godot's Crypto.verify checks it); the public half is compiled into
    launcher.pck (`src/runtime/launcher/launcher_release_key.gd`), the private half is in keep/
    (`release-signing/manifest-key.pem` on the machine that builds releases), never in a repository: build.sh checks
    the key before it exports and refuses a path inside a repository. Unsigned or badly signed is refused. The user
    (through the coordinator): **the launcher trusts a LIST of public keys**, the signing key and a spare
    (`keep/release-signing/spare-key.pem`, also copied offline); a manifest is good when any verifies it. The user,
    2026-12-01: **"Ok, lets go with RSA"**: RSA-3072, SHA-256 PKCS#1 v1.5, a list of trusted keys (main + spare).
    Rotation path: when a key must be retired, sign with the spare and ship a launcher whose list drops the old key
    and adds a new spare (`sign.py keygen --key <new spare>`). Sources are
    https or a folder (plain http to 127.0.0.1 only with INDEMMA_LAUNCHER_LOOPBACK_HTTP=1, a local check); a redirect
    from https to http is refused.
  - The user: "Got to be able to revert, if 5th pack file fails download". A failed download switches nothing; and
    now every file a switch replaces or drops is kept in `.previous/` until the game has started on the new release
    (PackLoader writes `.previous/started`); meanwhile the window offers **Go back to <release>**, and the release gone
    back from is held (`held` in the installed manifest) until a newer one is published. (Worker's: "started" = every
    pack loaded; the files go to `.previous/` instead of `.old`, so Windows' rename-aside of the running program is the
    same move.)
  - The user, 2026-12-01: **"Automatic updating should be togglable. right away on start"**. The window shows a
    checkbox "Update automatically" from the first moment. On: a check installs the update at once, then Play (the
    flow before). Off: it still checks (the signed-manifest check always runs first), then says "Update available:
    <release>, <size>" with Update and Play (the installed release), and never downloads without a click; Offline
    start as before. Saved in `<root>/launcher-settings.cfg` (`[update] automatic`), the launcher's own file beside
    the install, outside the manifest, so it survives updates. DECIDED (coordinator, reversible): **default on**.
  - DECIDED (coordinator): **keep the install root** (no `<root>/indemma/` subfolder). Why: the launcher now deletes only
    files its manifest, journal or `.previous/previous.json` names (the `*.old` sweep is gone), so a foreign file in
    the folder is safe; a subfolder changes the layout PackLoader reads. Revisit with the per-platform archive
    (FEAT.450).
  - DECIDED (coordinator): **one automatic retry**, after 5 s (RETRYING), then a click. Why: no endless retry, an
    offline player sees the failure at once; only a broken download or a host that did not answer is retried, never a
    bad sum or a refused signature.
  - Worker's (reversible): a delta that is not there (404) is "no delta"; one that cannot be read or does not parse
    while a delta is installed fails the check (Retry / Offline start), never a silent fall back to the base. Parts
    and staged files are named by the first 12 hex of their sha256; `.update/` is swept of anything the plan does not
    name. A short part is kept; a longer one or a whole one with a wrong sum is deleted; a write error says the disk.
    Files in place with the right size and sha256 are adopted per file; a file already checked in this run with the
    same sum is copied, not downloaded (launcher.x86_64 is indemma.x86_64). `.update/lock` holds the pid. A free-space
    check (twice the bytes still to fetch) before downloading. Hashing yields a frame every 8 MB (VERIFYING). A switch
    that cannot finish stops the run ("close the game and Retry"). Manifest bodies are capped at 1 MB. Unsafe paths
    (absolute, `..`, backslash, drive colon, `.update`/`.previous`) and a release with no engine for this platform are
    plan problems. The game starts with the install folder as its working directory (Linux through /bin/sh; Windows
    relies on its start folder, FIX.760).
  - Worker's (reversible): packer.py names the engine `engine-<platform>`; `tools/release/merge.py` merges the
    platforms' manifests into the base release's one manifest (every other pack must be the same in each); two files
    of one flat name are refused when their sums differ (override.cfg is the same bytes in both engines).
  - Filed: FIX.760 (the Windows checks, review finding 13), FEAT.450 (the launcher as one archive per platform with its
    default sources compiled in). zstd downloads stay slice 4.

- 2026-12-01, the user: **"Btw, the launcher should start without updates server being available!"** Built (slice 3b,
  branch feat/launcher-424-offline): the update check (a manifest or signature read) gives a host
  `LauncherHttpSource.ANSWER_MS` = 5 s to resolve, connect and begin to answer, apart from the 30 s idle limit of a
  download in progress. When the base or the delta cannot be read (no DNS, no connection, no answer in time, a server
  error; NOT a 404 delta, which is "no delta") and a whole install is there (`can_start_offline`), the launcher is
  READY at once on the installed release: Play, the quiet line "Update server not reachable - playing <release>" and a
  "Check again" link (one click, no automatic loop); no automatic retry and no failure screen, the same with "Update
  automatically" on or off. Nothing is fetched or switched then (ADR 0207, never backwards): also a reachable base
  with a newer release is not installed while its delta does not answer. Nothing installed: as before (one automatic
  retry, then Retry; nothing to start). A download that breaks mid-way keeps its one automatic retry and Retry /
  Offline start (also when that retry then finds the server gone).
  Worker's (reversible): the 5 s is one deadline for connect and first byte per request (a redirect hop starts its
  own); a signature that cannot be read counts as unreachable like its manifest; a download's connect and first byte
  keep the 30 s limit.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: branch feat/launcher-424-s3 (slice 3, off main with slices 1 and 2)
Implemented: slices 1 and 2 (the install core; the window, launcher.pck, launcher.cfg; see Decisions). Slice 3, the
  hardening after the review (storage/reviews/2026-12-01/launcher.md, findings 1-12 and 14) and the user's asks:
  signed manifests with a trusted key list (LauncherSignature, LauncherReleaseKey; tools/release/sign.py keygen /
  check-key / sign / verify; build.sh signs, refusing a key inside a repository), sources telling MISSING from FAILED
  (a delta that cannot be read never downgrades), complete-body checks and kept short parts, parts named by sum and
  `.update/` swept, unsafe paths and a missing engine as plan problems, `.previous/` with Go back and a held release,
  PackLoader's started mark, adoption of files in place and same-sum copies, a lock, a free-space check, hashing on
  frames (VERIFYING), a stopped switch said, one automatic retry (RETRYING), "Update automatically" (AVAILABLE: Update
  / Play), the game started in the install folder, packer.py's engine-<platform> and tools/release/merge.py. ADR 0207.
Validation: tests/launcher_install_smoke.gd (93 checks), tests/launcher_run_smoke.gd (44), tests/launcher_http_smoke.gd
  (20, a server in the test's process on 127.0.0.1), tests/test_release_sign.py, tests/test_release_merge.py,
  tests/test_release_packer.py. Real check: a full build.sh (signed), then a launcher-only folder installed it through
  a local HTTP server (Godot verified the openssl signature; 2 files adopted, the executable copied, 3.96 GB fetched),
  a second launcher fetched nothing, the installed game loaded every pack headless.
Slice 3b (feat/launcher-424-offline): the quick offline start above; tests in launcher_run_smoke (a closed port on
  127.0.0.1: READY in under 3 s, no retry, Check again, Play; automatic off; delta down with a newer base: nothing
  fetched; nothing installed: FAILED with Retry; a short download retried once), launcher_http_smoke (503 and a
  silent host FAILED within the answer limit; the limit at most 5 s), launcher_install_smoke (`unreachable`).
Next action: (4) zstd downloads (ADR 0193); (5) the graphics check (after FIX.730 and R5b); (6) the data-collection
  question writing install.cfg; FIX.760 (Windows); FEAT.450 (one archive per platform, compiled default sources).
Blockers / unverified: TLS against GitHub and R2 untested (the local check spoke http to 127.0.0.1 through
  INDEMMA_LAUNCHER_LOOPBACK_HTTP); Windows (FIX.760: renaming the running launcher and pack, tasklist for the lock, the
  working folder); macOS install root open (FEAT.426); the repository and R2 names are placeholders (FEAT.441,
  FEAT.425); the spare private key must also be copied offline by the user.
Slice 4 (feat/release-delta-424, 2026-12-02): zstd downloads and the update service's tools (plan steps 2, 3 and the
  code of 4-5). tools/release/compress.py (64 MiB standalone zstd frames, level 19, window 2^26 = the chunk; names
  `<file>.<sha12 of the whole file>.zst.<n>` so a name never stands for other bytes; build.sh runs it before signing),
  the launcher fetching chunk by chunk (ReleaseManifest chunks, LauncherPlan checks and counts them, the installer
  resumes per chunk, unpacks in memory, cuts a half-added tail, free space = chunks to come + unpacked bytes),
  tools/release/delta.py (signed delta + upload list; refusals), tools/release/publish.py (R2 through wrangler
  `r2 object put|get|delete --remote` with the Cloudflare login already on the release machine, no other key (the
  user, 2026-12-02, "We have a key from before, right?": the wrangler login); dry run by default, manifest last, old
  objects and a broken publish's uploads (journal) deleted, read back, lock, 300 MiB per object refused above),
  tools/release/publish_base.py (GitHub draft, dry run by default), services/releases-worker (not deployed).
  Measured on a real Windows build: 4.12 GB -> 2.56 GB (62 %), 240 s at 6 jobs. Notes: <storage>/release-delta/NOTES.md.
  Nothing uploaded or released by this branch. The Worker was deployed 2026-12-02 by the Release build session (the
  user's "Yes, create both"): https://indemma-releases.mume3d.workers.dev (version f06d4bb6; /delta/manifest.json 404
  while the bucket is empty); build.sh's RELEASE_DELTA_URL now defaults to its /delta.

Slice 5 (feat/logo-screen, 2026-12-05; ADR 0209): the launcher's window stands on the logo screen (LogoScreen in core,
  INDEMMA, the tengwar, the Quenya line): its bar is the download's (full once installed), the status line, details and
  buttons under the logo, "Reset to a fresh start…" (FEAT.510) in the top right corner; the window is 1024x640. The
  Launcher preset lists the logo's script, scene, fonts and tengwar; tests/test_launcher_export.py now also checks every
  resource a listed file names is listed. Pictures: <storage>/logo-screen/.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: feat/launcher-424-offline
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

### Slice 5 (2026-12-05, the first public release v0.0.1, branches release/test-1204 and fix/publish-base-draft)

- v0.0.1 published on GitHub Releases (https://github.com/lachupe/indemma/releases/tag/v0.0.1), cut 976cdc6f7, base
  kind, Linux + Windows, 91 assets, 2653 MB; a player downloads indemma-launcher-linux.tar.gz (28.4 MB) or
  indemma-launcher-windows.zip (38.2 MB). Build: Linux 10 min (4023 MB raw, 2524 MB in 79 chunks), Windows 10 min
  (4096 MB, 2540 MB), Windows with --previous=linux so every non-engine pack is the Linux build's bytes (merge.py).
- Checked on the test machine: a launcher-only folder installs from the staged release folder (22 files, 2.50 GB) and
  the game loads every pack headless; the private test 0.0.1-test.1 installed the same over http on Linux and under Wine.
- Fixed on the way: build.sh failed at its last check on every build since slice 4 (chunks/ loose); the launcher
  archives (publish_base.py); CREDITS.md + LICENSE.txt shipped (FEAT.418); INDEMMA_LAUNCHER_TEST_HTTP admits
  private-network http (test releases); publish_base.py uploads into an existing draft; promote.py's ROLE lookup and
  its release/* branch clash; the workflow no longer attaches loose native libraries; FEAT.511 (128 MiB parts, twins
  share chunks).

### macOS (2026-12-06, branch ci/macos-release; ADR 0278)

- Decided by the macOS worker, 2026-12-06 (the user's task "getting macos release to work"; technical): on a Mac the
  launcher installs into `~/Library/Application Support/indemma-game` (the game's user folder is `.../indemma`, and
  APFS is case-insensitive), never into the signed app; its platform is `macos.universal` (one engine for arm64 and
  x86_64). Why: a signed `.app` must not be written, and the engine is one universal file.
- Decided by the macOS worker: the downloaded `Indemma.app` is a starter. It copies its `launcher.cfg` into the install
  root and, once an installed launcher is there, starts it (`LauncherRun.start_from_app`, only the wipe flags passed on)
  and quits; the first time it installs the release itself, and the restart then runs the installed launcher. Why: the
  launcher updates itself as on Linux (its pack in the root), and the signed app never changes.
- Fixed on the way: a running game's mark and another launcher's lock were read through `/proc`, which a Mac does not
  have (every mark looked gone there); `ps -o comm=` names the full path on a Mac. Both are now one `ps` read for every
  Unix (`LauncherInstaller.process_named`), the name compared by its file part.
- The launcher prints each step it enters (`launcher: step READY`), so a headless run can be followed.
- Checked on GitHub's macOS runner: the app starts headless natively and under Rosetta 2 and reads the real signed
  v0.0.1 manifest (refused: no engine for macos.universal, as expected; run 47651663741). The install/update check on
  the runner (tools/release/macapp/release_check.sh) was still running at hand-over (run 47655250712). Not checked: a
  real Mac (window, Metal, keyboard).

## Closed 2026-12-09

The user, 2026-12-09, looking at the release track on the status page: "It seems lots of release tickets are actually
done. Launcher, releases on windows, linux and mac etc. Clean up". The launcher installs and updates the releases v0.0.1 and v0.1.0 (slice 5 and the macOS block below); later launcher work has its own tickets (the Graphics panel, the What's new text, FEAT.558).
