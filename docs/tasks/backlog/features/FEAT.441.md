---
id: "FEAT.441"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "a27833ebd048 2026-12-05"
asked_user: "2026-12-08 a27833ebd048 4f27d3e19077cf25 the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
branch: "feat/logo-screen"
stage_note: "acceptance question (tests cover the rename tool; the title, launcher, download and About page show only on a release build): do they all say Indemma, never mume3d?"
---

# FEAT.441 — Indemma: the player-facing places that still say mume3d (window title, launcher, releases, about) (ADR 0192)
## Goal and scope

<!-- rename_repos: keep-file (this record names the old name on purpose) -->

ADR 0192: the project's official name is Indemma (logo: docs/brand/indemma-tengwar.png). First this ticket listed only
the player-facing places that still said mume3d. On 2026-12-01 the user widened it to the whole name, in the FEAT.448
freeze, in one go:

- "We wanted to hold everyone once and rename the repos."
- "Renaming - we also have to rename the skills now :(" (FEAT.452)
- "Did we really finish renaming? No mume3d in any menus, docs etc? Scripts?"
- asked how far the freeze should go (repos + skills + player-facing; everything at once including internal names;
  repos + skills only): "Do all at once. Less issues".
- on the history: "Docs, the historic ones can stay as they are".

Scope, all at once (`tools/rename_repos.py --names`, which implies `--skills`, with `--siblings`): every "mume3d" in any
spelling in the current files of the game repository, MMapper's `mume3d` branch sources, the libs, and the READMEs of
the knowledge repository and the store becomes Indemma (the product name in prose and the UI) or indemma (paths,
values, file and folder names), MUME3D_X becomes INDEMMA_X:
- player-facing: the start screen ("Starting Indemma"), the window title (application/config/name "Indemma"), the
  launcher's window and title, #createticket's help, the data collection texts, the User-Agent, the release files
  (indemma.x86_64, indemma.exe, indemma.pck), play.sh, the boot splash (assets/boot/splash.png, redrawn on the
  branch), the README and NOTICE;
- user data: the release's and the launcher's user folder <data>/indemma (was mume3d) and the checkout's
  app_userdata/Indemma (was "MUME · Room Playground") with a one-time move at the game's start, the renderer file's
  [mume3d] section read and renamed to [indemma] (UserDataMigration, tests/user_data_migration_smoke.gd); the key preset
  "mume3d" falls back to the default preset, now named indemma; the user's key files under ~/.config/indemma, else the
  old ~/.config/mume3d (bake/paths.py user_config());
- interop: no wire token carries the name: Core.Hello's "client" (MMapper shows it as the client's name) and the quiet
  command ids are the game's own; both change with no alias;
- internal: identifiers, variables (the old MUME3D_* still read: tools/env_names.sh through tools/machine.sh, and
  bake/paths.py env()), paths in tools, tests, the bake's comments, docs and skills, file names (git mv), MMapper's
  submodule path external/indemma-libs, the libs' CMake options (INDEMMA_LIBS_TESTS, INDEMMA_LIBS_CORE);
- folders beside the checkout (store, libs, knowledge, the landing and mapedit worktrees, the main checkout over ssh):
  the Indemma name first, the old one where only that is there (bake/paths.py sibling_checkout()), so each machine
  renames its folders when it likes.

Stays mume3d, on purpose (printed by every run of the tool): the Cloudflare Worker, D1 database and R2 bucket names and
the workers.dev host; links into the old repository's commits; MMapper's branch `mume3d` (a GitHub ref); history
(CHANGELOG, docs/history, docs/adr, docs/archive, docs/tasks/archive, docs/reviews, docs/perf/measurements, closed
records, dated record lines, the knowledge repository's and the store's dated folders) and the names of kept history
files; the fallback lines marked `rename_repos: keep`; the runbook and the rename tool.

## Acceptance

- A player sees Indemma, never mume3d, in the game, the launcher and the download.
- After the apply, `git grep -i mume3d` in the current files finds only what the tool's "stays" list names.
- A player's settings, profiles and rules come along to the new user folder on the first start; a machine with the old
  folder names and variables keeps working.
- The rename changes no bake output (bake/stale.py on the renamed tree).

## Validation

tests/test_rename_repos.py, tests/user_data_migration_smoke.gd, tests/test_store_paths.py (OldNamesTest); the dry run
of `--names --siblings`; a scratch clone with everything applied: quick gate, the Python tests, bake/stale.py; a release
start after the first release under the new names.

## Decisions and evidence

- ADR 0192 (the user, 2026-11-30).
- 2026-12-01, the user (quoted above): all at once, internal names included; historic docs stay. FEAT.448 runs it
  (runbook step 3, `--names` with `--skills`).
- Prepared on branch prep/indemma-names; the dry run and the scratch proof in <storage>/indemma/
  (dryrun-names-1201.txt, names-worker-log.md).

## Handoff / resume

Updated: 2026-12-01 21:55 CET
Commit: feat/indemma-names-last (this commit); the names pass itself landed in the rename (FEAT.448, main aed458f61)
Implemented: everything in the scope landed with the rename. Measured on main 7ad524752: `git grep -i mume3d` outside
the history folders finds only the tool's "stays" list (MMapper's branch `mume3d`, the Cloudflare Worker, D1, bucket and
workers.dev host, `rename_repos: keep` fallbacks, UserDataMigration's old names and its test, dated study paths in
data/overlays and data/world/readings) and 232 ticket records (history). Player-facing, checked: project name
"Indemma", the launcher's window "Indemma launcher", the User-Agent "indemma-launcher", the boot splash ("Indemma,
Starting...", seen), release files indemma.*. This commit fixes the last two: the web export's page description
("MUME 3D map explorer." -> "Indemma, a 3D window on MUME.") and a test comment naming the old user folder.
Validation: the grep above; quick gate on this branch
Next action: none; a look at the launcher and game window titles comes with the first release build (FEAT.418)
Blockers / unverified: none for players: no release under the old names was ever installed, so no install has
mume3d.* files for the launcher to replace

Slice 2 (feat/logo-screen, 2026-12-05; ADR 0209 decision 1, slice 1): the user on v0.0.1, 2026-12-05: "Why is the
  launch sreen still stating 3d window to mume, no quenya logo?" The logo screen, src/runtime/core/logo_screen.gd (+
  .tscn): INDEMMA in Cinzel Decorative, the tengwar (assets/brand/indemma-tengwar.png, docs/brand's tinted) under it
  and smaller, the Quenya line in italic Cormorant Garamond, a short bar, on the warm vignette (the approved draft
  <storage>/guide-draft/render/00-logo-screen.png). Fonts from google/fonts (OFL, fetched 2026-12-05) in assets/fonts
  with their OFL text; provenance rows; CREDITS.md now ships the OFL texts (credits.py license_file). The launcher's
  window stands on it (FEAT.424). tools/make_boot_splash.py draws assets/boot/splash.png from the screen's own
  constants; boot_splash/bg_color is the vignette's edge. The web export's description now gives the Quenya line.
  Facts row start.logo_screen. Not in this slice: the game showing the logo screen after the splash, Play waiting,
  the guide (decisions 2-4). Pictures: <storage>/logo-screen/.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture at all: the window title, launcher window and title, start screen/boot splash and the repo-wide rename are not shown anywhere
Missing view: not a room picture: the game window's title bar ('Indemma'), the launcher's window and title, the boot splash and the logo screen ('Starting Indemma'); plus a text check: git grep -i mume3d outside the tool's stays list

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no: no picture at all (FEAT.441/ holds only ticket.md); the words ask for the player-facing name (window title, launcher, releases, about), which no room picture can show
Missing view: not a room picture: the game window's title bar reading 'Indemma', the launcher's window and title, the boot splash and the logo screen ('Starting Indemma' / INDEMMA with the tengwar), the About page; plus the text check git grep -i mume3d outside the rename tool's stays list
