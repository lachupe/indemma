# Runbook: fresh public repos with indemma names (FEAT.448)

Moved into the repo 2026-12-01 from the scratch audit `public-audit.md` (storage tmp) (organization review finding 5c);
paths are written `<storage>/` (the storage folder beside the checkouts) and `<workspace>/` (the folder that holds the
checkouts); machines by role. This copy is the one to keep current.

## 0. Before anything

- Both machines reachable (ssh from each to the other works; the channel answers) and one named coordinator session
  runs the whole runbook (FEAT.449 names it).
- The acceptance lines of FEAT.448 read; no branch crosses the freeze: in-flight branches are landed, handed over or
  parked in step 1, and gate records (`gate-results/`) do not carry over.

Prepared 2026-11-30. **Nothing below has been run.** The coordinator confirms the go and the names with the user
first. The Coordinator (`ROLE=integrator`) runs every step on the test machine over ssh to the test machine (`TEST_HOST`), except the edit machine's own block in
step 7. `$D` is the day's date (`D=2026-12-NN`); `$GAME` is the game repository's new name (`indemma`, recommended).

**Tool:** `tools/rename_repos.py` on branch `prep/indemma-repos`, cut from origin/main `075ceb0bb`. The branch is
local on the test machine only, in worktree `<workspace>/mume3d-rename`, and is not pushed.
- It is a dry run unless you pass `--apply`. `--siblings` also covers MMapper (`.gitmodules` only), the libs, the
  knowledge and the store checkouts.
- `--game=indemma|indemma-main` sets the game repository's name.
- `--skills` (FEAT.452) also renames the 34 `mume3d-*` skills to `indemma-*` in this checkout: folders and their
  `.agents/skills` links (`git mv`), the `name:` lines and every mention of a skill folder's name outside the history.
  `--skills-also=FILE` rewrites a file outside the checkout the same way (the workspace AGENTS.md, the memory files).
- With `--apply` it refuses (exit 3, nothing written) when one of its code patches no longer fits a file that changed
  since. The store files are the likeliest case, because the Assets reshaping session owns them. Fit that patch by hand
  in `CODE_PATCHES`, then run it again.
- Dry run on 2026-11-30:
  - game repo: 57 files, 217 lines, 14 code patches;
  - MMapper: 1 line;
  - libs: 5 lines; knowledge: 5 lines; store: 5 lines.

**Decisions this runbook assumes** (each one is a question for the user, listed at the end):
- The game gets fresh history in a new repository `lachupe/$GAME`.
- `mume3d-libs` is copied with its five commits into `lachupe/indemma-libs`, because MMapper pins one of its commits.
- The store and the knowledge repository are renamed in place and keep their history. Both stay private.
- MMapper keeps its name and history. Only its `.gitmodules` URL changes.
- The 2050 `refs/tickets/*` refs are not carried over. They are re-seeded instead.

### 1. Freeze

1. The Coordinator announces the freeze on the laptop channel (`<storage>/laptop-channel/` on the test machine) and to every
   session. From then on:
   - no `tools/land.sh` or `tools/land_package.sh`;
   - no `tools/task_index.py new`, `tools/adr_index.py reserve` or `tools/hand_ids.py new` (they reserve IDs on
     origin);
   - no `tools/store.sh push`.
2. Every session does one of three things:
   - lands what is ready;
   - pushes its branch and hands over (branch, SHA, gate evidence);
   - parks: commits WIP plus a short state note, and pushes the branch.
   Then list what is still open:
   ```bash
   cd <workspace>/mume3d && git fetch -q origin && git worktree list
   for w in $(git worktree list --porcelain | sed -n 's/^worktree //p'); do
     printf '%s %s\n' "$w" "$(git -C "$w" status --porcelain --untracked-files=no | wc -l)"; done   # every count is 0
   git for-each-ref --format='%(refname:short) %(objectname:short)' refs/remotes/origin > <storage>/indemma/indemma-$D-branches.txt
   ```
3. Wait for every package and bake job on its record (`tools/wait_for.sh NAME`). Nothing may be running.
4. Land, through `tools/land.sh` as usual, before the snapshot:
   - `docs/public-release` (`9f195696c`: LICENSE GPL-3.0, NOTICE.md, the README for players, `.wrangler/` in
     .gitignore);
   - `prep/indemma-repos` (the tool and its test; text and tool only, the gate passed on 2026-11-30). It is local on
     the test machine only, so push it first: `git -C <workspace>/mume3d-rename push -u origin prep/indemma-repos`.
   Then make the main checkout current: `tools/sync_checkout.sh`.

### 2. Rollback point (before any change on GitHub)

```bash
cd <workspace>
for r in mume3d MMapper mume3d-libs mume3d-knowledge mume3d-store; do
  printf '%s %s %s\n' "$r" "$(git -C $r rev-parse --abbrev-ref HEAD)" "$(git -C $r rev-parse HEAD)"; done \
  | tee <storage>/indemma/indemma-$D-rollback.txt
git -C mume3d tag -a pre-indemma-$D -m "Last commit before the move to lachupe/$GAME" origin/main
git -C mume3d push origin pre-indemma-$D
git -C MMapper tag -a pre-indemma-$D -m "Before the indemma-libs URL" lachupe/mume3d && git -C MMapper push lachupe pre-indemma-$D
git clone -q --mirror https://github.com/lachupe/mume3d.git <storage>/indemma-$D-mume3d-mirror.git   # ~1 GB, the test machine only
```
**Rolling back:**
1. Unarchive `lachupe/mume3d` (`gh repo unarchive lachupe/mume3d --yes`).
2. Rename the store and the knowledge repository back (`gh repo rename mume3d-store --repo lachupe/indemma-store --yes`,
   and the same for knowledge). GitHub keeps redirects both ways until a name is reused.
3. On each machine, set the remote URLs back to the old names (step 7, in reverse).
4. In each checkout: `git checkout -B main pre-indemma-$D`.
5. Revert the rename commit on the old main.

The new repositories can stay unused, or be deleted with the user's yes. Nothing in the old repositories is rewritten,
so the rollback loses no history.

### 3. Rename commit (on the old repositories, the last commit of their history)

```bash
cd <workspace>/mume3d && git fetch -q origin
git worktree add -b prep/indemma-apply <workspace>/mume3d-indemma origin/main && cd <workspace>/mume3d-indemma
python3 tools/rename_repos.py --game=$GAME --names --siblings --quiet  # counts; then without --quiet, read every line
python3 tools/rename_repos.py --game=$GAME --names --show-kept | grep '^kept:'   # what stays mume3d, each line
python3 tools/rename_repos.py --game=$GAME --names --apply               # this checkout: names, skills, moves staged
tools/worktree_setup.sh && tools/quick_gate.sh                           # plain, once
python3 bake/stale.py                                                    # expect exit 3 (Godot code only): a probe
git add -u && git -c user.email=lachupe@gmail.com commit -m "Indemma: the repository names, the skills and every internal name (tools/rename_repos.py --names; FEAT.441, FEAT.448, FEAT.452)"
```
- `--names` (FEAT.441, the user 2026-12-01: "Do all at once") implies `--skills`. It prints what stays mume3d and why.
- Land it with `tools/land.sh`. The Python bake code changes only in comments (its key holds the syntax tree), but the
  Godot steps' scripts and project.godot are keyed by their bytes, so bake/stale.py says "only the Godot code changed":
  land after a passed probe (`bake/release.sh --probe`, then `stale.py probed-ok`), no bake. The scratch proof of
  2026-12-01 is in `<storage>/indemma/names-worker-log.md`.
- It rewrites `tools/store*`, `data/store.json` (the `store` URL) and the generated `.gitignore` STORE-PACKS block on
  the day. Nobody edits those by hand, and the Assets reshaping session has handed over by now.
- The libs first (MMapper's submodule commit must have the new CMake option names INDEMMA_LIBS_CORE/TESTS):
  ```bash
  git -C <workspace>/mume3d-libs switch -c prep/indemma-names origin/main
  python3 <workspace>/mume3d/tools/rename_repos.py --repo=<workspace>/mume3d-libs:sibling --names --apply
  git -C <workspace>/mume3d-libs commit -qam "Indemma names (FEAT.441)" && git -C <workspace>/mume3d-libs push origin HEAD:main
  ```
- MMapper (branch `mume3d`, never `master`), done in an MMapper worktree. `--names` also moves the submodule to
  `external/indemma-libs` (gitlink and .gitmodules); then point it at the libs commit above:
  ```bash
  git -C <workspace>/MMapper worktree add -b prep/indemma-libs <workspace>/MMapper-indemma lachupe/mume3d
  python3 <workspace>/mume3d/tools/rename_repos.py --repo=<workspace>/MMapper-indemma:mmapper --names --apply
  git -C <workspace>/MMapper-indemma submodule update --init external/indemma-libs
  git -C <workspace>/MMapper-indemma/external/indemma-libs checkout -q <the libs commit above>
  git -C <workspace>/MMapper-indemma add -A external/indemma-libs .gitmodules && git -C <workspace>/MMapper-indemma commit -qam "Indemma names; submodule external/indemma-libs at lachupe/indemma-libs (FEAT.441)" \
      && git -C <workspace>/MMapper-indemma push lachupe prep/indemma-libs
  ```
  Build it once (`cmake --build`; its CMake cache names the old path: configure again) before merging into `mume3d`
  the usual integrator way after step 5. The branch keeps its name `mume3d` (a GitHub ref; see FEAT.441).
- The knowledge repository's and the store's READMEs (outside their dated folders), in each checkout:
  ```bash
  python3 <workspace>/mume3d/tools/rename_repos.py --repo=PATH:sibling --names --apply
  ```
  Then commit and push in that repository.

### 4. Snapshot: the game repository with fresh history

```bash
cd <workspace>/mume3d && git fetch -q origin && test "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)"
FROM=$(git rev-parse origin/main)
gh repo create lachupe/$GAME --private --description "Indemma: a 3D client for MUME (GPL-3.0)"   # private until the public flip
SNAP=$(GIT_AUTHOR_NAME=lachupe GIT_AUTHOR_EMAIL=lachupe@gmail.com GIT_COMMITTER_NAME=lachupe GIT_COMMITTER_EMAIL=lachupe@gmail.com \
  git commit-tree "$FROM^{tree}" -m "Indemma as of lachupe/mume3d $FROM ($D)

Licence: GPL-3.0 (LICENSE; NOTICE.md lists what it does not cover). The history before this commit is in the
archived private repository lachupe/mume3d; commit IDs named in docs, tickets and CHANGELOG resolve there.")
git push https://github.com/lachupe/$GAME.git "$SNAP:refs/heads/main"
echo "$FROM $SNAP" >> <storage>/indemma/indemma-$D-rollback.txt
git tag -a indemma-snapshot-$D -m "The old main the snapshot $SNAP was taken from" "$FROM" && git push origin indemma-snapshot-$D
```
- **Size:** the tree is 13 118 files and 163 MB, and its largest file is 12.3 MB (`data/overlays/props.json`). The
  push sends one commit, well under GitHub's limits.
- **Licence:** `LICENSE` (GPL-3.0) comes from step 1.4. Check `gh api repos/lachupe/$GAME/license` after the push.
- **Not carried:** the 265 branches, the 27 tags and the 2050 `refs/tickets/*`. They stay in the archived old
  repository. Old commit IDs in docs, tickets and CHANGELOG resolve there, and the `pre-indemma-$D` tag marks the end.
- **Archive the old repository** only after step 9 has passed:
  ```bash
  gh repo archive lachupe/mume3d --yes
  ```
  It stays private. Archiving makes it read-only, which also freezes it for good.

### 5. Re-seed the ID allocators (in the new repository, before anyone runs `new`)

How the tools read the IDs:
- `tools/task_index.py reserve()` takes the next number as max+1 over three sets:
  - `git ls-remote origin 'refs/tickets/<PREFIX>.*'`;
  - the records `docs/tasks/backlog/*/<PREFIX>.<N>.md` on `origin/main`;
  - the local records.
- It then reserves that number by pushing `refs/tickets/<PREFIX>.<N>` with an empty lease, so the ref must not exist.
- `tools/adr_index.py reserve` adds the `docs/adr/NNNN-*.md` files to that maximum.
- `tools/hand_ids.py new` adds the overlay ids (HS, LH, ...) to it.

The records and ADR files come along in the snapshot. Numbers that were reserved but never landed exist only as refs,
so seed one ref per prefix at today's maximum, all pointing at `$SNAP`.

On 2026-11-30 the maxima were:

| Prefix | Max |
|---|---|
| ADR | 197 |
| FEAT | 442 |
| FIX | 744 |
| HS | 821 |
| LH | 66 |
| LW | 1 |
| MAPEDIT | 1319 |
| MS | 3 |
| NC | 2 |
| NR | 2 |
| PERF | 46 |

Recompute them on the day:
```bash
cd <workspace>/mume3d
git ls-remote https://github.com/lachupe/mume3d.git 'refs/tickets/*' | sed -E 's#.*refs/tickets/##' \
  | awk -F. '$2 ~ /^[0-9]+$/ { if ($2+0 > m[$1]) m[$1] = $2+0 } END { for (k in m) print k "." m[k] }' | sort > <storage>/indemma/indemma-seeds.txt
cat <storage>/indemma/indemma-seeds.txt                                    # one line per prefix, e.g. FEAT.442
git push https://github.com/lachupe/$GAME.git $(sed "s#.*#$SNAP:refs/tickets/&#" <storage>/indemma/indemma-seeds.txt)
git ls-remote https://github.com/lachupe/$GAME.git 'refs/tickets/*'   # the same lines, all at $SNAP
```
Check from a checkout already switched to the new origin (step 7). These print the next numbers without reserving any:
```bash
python3 -c 'import sys; sys.path.insert(0,"tools"); import task_index as t; r=t.load(); print({p: t.next_number(p, r, reserved=t.reserved_numbers(p)) for p in ("FEAT","FIX","MAPEDIT","PERF")})'
python3 -c 'import sys; sys.path.insert(0,"tools"); import task_index as t; print("ADR", max(t.reserved_numbers("ADR")) + 1)'
```
The first new FEAT must be 443, not a number below it.

### 6. The other repositories

- **mume3d-libs → indemma-libs.** Copy it with its history: 5 commits, already public, nothing in the audit.
  - MMapper's gitlink pins `0c3760dd`. Keeping the history keeps that commit valid in the new repository.
  - The old repository stays archived, so old MMapper commits still find their submodule.
  ```bash
  gh repo create lachupe/indemma-libs --public --description "MMapper's MUME libraries for Indemma (mumetext, mumesync, mumeproto, mumecore)"
  git -C <workspace>/mume3d-libs push https://github.com/lachupe/indemma-libs.git 'refs/heads/*:refs/heads/*' 'refs/tags/*:refs/tags/*'
  gh repo archive lachupe/mume3d-libs --yes                     # after MMapper's `mume3d` branch points at the new URL
  ```
  A GitHub rename (`gh repo rename indemma-libs --repo lachupe/mume3d-libs`) would also work and keep a redirect. The
  copy is recommended because the task asks for the old repositories to stay archived.
- **The store: rename in place, keep its history, stay private.** Recommended.
  ```bash
  gh repo rename indemma-store --repo lachupe/mume3d-store --yes
  ```
  Reasons:
  - It is 2.7 GB packed (4.0 GB `.git`). A fresh snapshot means re-uploading about 3 GB and then re-cloning it on every
    machine.
  - `data/store.json` records a store `commit`. That commit stays valid only if the store keeps its history.
  - Its history has no finding: no closed-licence file was ever committed to the game, and the store is private
    anyway.
  - Under ADR 0181/0193 the closed packs (paid or bought assets, Freyja's paintings) must never reach a public
    repository. The ADR 0193 split into a library, a release store and a CLOSED store is the Assets reshaping session's
    work. It will create its own new repositories, and their names go into `NAME_MAP` then.
  - The release packs are separate: they go to GitHub Releases or R2, as their own products.
  - GitHub redirects the old URL, so un-switched machines keep working until step 7.
- **The knowledge repository: rename in place, stay private** (ADR 0141: private and whole).
  ```bash
  gh repo rename indemma-knowledge --repo lachupe/mume3d-knowledge --yes
  ```
  Make it public later only by the user's word, after its own audit.
- **MMapper:** no rename, no new history. Merge `prep/indemma-libs` (step 3) into `mume3d` and push it to
  `lachupe mume3d`.

### 7. Every machine (the test machine first, then the edit machine). Same order on each.

Do this once per machine, with no session running there. Paths are relative to the folder that holds the checkouts
(`<workspace>`).
```bash
cd <workspace>
# 7.1 the game: switch in place (keeps machine.conf, .godot, the installed packs, native/bin, every worktree)
git -C mume3d remote set-url origin https://github.com/lachupe/$GAME.git
git -C mume3d fetch -q --prune origin '+refs/heads/*:refs/remotes/origin/*'
git -C mume3d status --porcelain --untracked-files=no | grep -q . && echo "STOP: the checkout is dirty"
git -C mume3d checkout -B main origin/main                 # same tree as before, new history; check `git diff indemma-snapshot-$D` is empty
git -C mume3d branch -u origin/main main
# 7.2 siblings: new URLs; rename the folders (the code falls back to the old names, so this may wait)
git -C mume3d-store remote set-url origin https://github.com/lachupe/indemma-store
git -C mume3d-libs remote set-url origin https://github.com/lachupe/indemma-libs.git
git -C mume3d-knowledge remote set-url origin https://github.com/lachupe/indemma-knowledge.git
mv mume3d-store indemma-store && mv mume3d-libs indemma-libs && mv mume3d-knowledge indemma-knowledge
# optional, any time later (the code tries the Indemma name first, then the old one: bake/paths.py sibling_checkout(),
# channel.sh, gem_shots.py, mapedit_batch.py): the landing worktree (git worktree move mume3d-landing indemma-landing),
# the mapedit batch checkout (indemma-mapedit), and the main checkout itself (mume3d -> indemma: git worktree repair in
# every worktree afterwards; .godot is rebuilt by tools/worktree_setup.sh). Keys in ~/.config/mume3d may move to
# ~/.config/indemma (both are read). The user folder moves by itself at the game's first start (UserDataMigration).
# the moved checkouts' worktrees (the test machine: mume3d-libs-5a/-5b/-5c, mume3d-knowledge-bm/-elven/-riv) point at the old folder:
for r in indemma-libs indemma-knowledge indemma-store; do
  git -C $r worktree repair $(git -C $r worktree list --porcelain | sed -n 's/^worktree //p' | grep -v "^$PWD/$r\$"); done
# 7.3 MMapper: the new submodule URL (main checkout and each MMapper worktree)
git -C MMapper fetch -q lachupe && git -C MMapper merge --ff-only lachupe/mume3d
git -C MMapper submodule sync --recursive && git -C MMapper submodule update --init external/indemma-libs   # the old external/mume3d-libs folder may be deleted
# 7.4 the store, the native libraries, Godot
cd mume3d && tools/store.sh check && tools/store.sh pull
python3 tools/native_libs.py                               # rebuilds libmumecore_godot.so: the libs checkout's key changed
tools/sync_checkout.sh                                     # packs, native libraries, import, for this commit
# 7.5 the skills' new names (FEAT.452) in this machine's files outside the checkout: the workspace AGENTS.md and the
#     agents' memory files (dry run first; the old names are known from the renamed folders)
python3 tools/rename_repos.py --skills --quiet --skills-also=../AGENTS.md $(printf -- '--skills-also=%s ' <memory folder>/*.md)
```
- **The edit machine** (no keep/) runs the same block, after the test machine has finished and only on the
  Coordinator's word on the laptop channel.
- **Worktrees:**
  - Existing worktrees keep their old branches (see step 8). Old remote-tracking refs are gone after the `--prune`
    fetch; the old objects stay until the gc below.
  - Every new worktree is cut from the new `origin/main`, and `tools/worktree_setup.sh` runs before its first Godot
    run.
- **Later, once step 8 is done**, gc on each machine (the old history stays in the archived repository and the test
  machine's mirror):
  ```bash
  git -C mume3d reflog expire --expire=now --all && git -C mume3d gc --prune=now
  ```

### 8. Open worktrees and branches

- A branch of the old history cannot merge into the new main, because the histories are unrelated. Its commits have
  to be replayed onto the snapshot.
- The snapshot's tree equals the old main tagged `indemma-snapshot-$D`. A branch therefore carries over with a rebase onto the snapshot
  from its merge base with the old main.
- Only branches a session wants to carry over move: the in-flight list from step 1.2. Stale ones stay in the archive.

```bash
OLD=indemma-snapshot-$D                  # the tag: the old main the snapshot was taken from
B=feat/settings-interface-432            # for example
git -C <workspace>/mume3d-int432 status --porcelain | grep -q . && echo "commit or park first"
git -C <workspace>/mume3d-int432 rebase --onto origin/main "$(git merge-base $B $OLD)" $B   # conflicts as with any rebase onto main: resolve, never `add -A`
git -C <workspace>/mume3d-int432 push -u origin $B                                            # to the NEW origin
```
- **Patch alternative,** for a branch that is easier to bring as one diff:
  ```bash
  git diff "$(git merge-base $B $OLD)" $B > <storage>/indemma/$B.patch
  ```
  Then, on a fresh worktree from `origin/main`: `git apply -3 <storage>/indemma/$B.patch`.
- **Detached worktrees** (`mume3d-shots`, `mume3d-skills`, `.claude/worktrees/verifier`) are re-created from
  `origin/main`.
- **MMapper's branches** need nothing. Its history is unchanged.
- **The store's and knowledge's branches** need nothing either: they were renamed in place.

### 9. Checks after

On the test machine, in this order. Each result goes to the channel.
1. `tools/quick_gate.sh` (plain) in the main checkout: it must pass.
2. `tools/store.sh check`: the record matches the renamed store checkout. Then
   `python3 tools/store_paths.py repo; python3 tools/native_libs.py libs-dir; python3 tools/store_paths.py knowledge`.
   All three must print the `indemma-*` folders, or the old ones on a machine not yet renamed.
3. **GUI start:**
   - Headless first: `./run.sh --quiet --headless --script tests/start_screen_smoke.gd` and
     `tests/startup_in_game_smoke.gd`.
   - Then one windowed start, `./run.sh`, only after asking the user (SCREEN `ask`).
4. **Fresh clone from a clean folder.** This stands in for a clean machine; a real one is better.
   ```bash
   T=$(mktemp -d) && cd $T
   git clone -q https://github.com/lachupe/$GAME.git mume3d && git clone -q https://github.com/lachupe/indemma-libs.git
   git clone -q --recurse-submodules -b mume3d https://github.com/lachupe/MMapper.git
   grep -n indemma-libs MMapper/.gitmodules && git -C MMapper/external/indemma-libs log -1 --oneline
   cd mume3d && git ls-remote origin 'refs/tickets/*' | wc -l                 # the seeds only
   MUME_STORE_REPO=<workspace>/indemma-store tools/store.sh check              # or a full store clone on a clean machine
   python3 tools/native_libs.py && tools/quick_gate.sh
   ```
5. **IDs:** the check at the end of step 5. Then one real `tools/task_index.py new` for the next ticket, which must
   get today's max+1.
6. **Then unfreeze:**
   - archive `lachupe/mume3d` and `lachupe/mume3d-libs`;
   - announce the new URLs;
   - `land.sh` works against the new origin (the MMapper remote is unchanged).

The public flip (`gh repo edit lachupe/$GAME --visibility public --accept-visibility-change-consequences`) is a separate
step, taken on the user's word.

### Open decisions for the user

1. **Game repository name:** `indemma` (recommended) or `indemma-main`.
   - For `indemma`: it is the project's name, the siblings carry the suffixes, and `indemma-main` reads like the
     branch `main`.
   - The tool takes either (`--game`).
2. **The store:** keep its history and rename it in place (recommended), or take a fresh snapshot (about 3 GB
   re-uploaded, the store commit in `data/store.json` re-recorded, every machine re-cloned).
   - Also: the names of the ADR 0193 split repositories (library, release store, closed store).
3. **`refs/tickets`:** re-seed one ref per prefix at today's maximum (recommended), or push all 2050.
   - The 2050 refs point at old-history commits, so pushing them would carry old objects into the public repository.
4. **The knowledge repository:** rename it and keep it private (recommended, per ADR 0141), or include it in the public
   set.
5. **The snapshot commit's author:** `lachupe@gmail.com`, as now, or a GitHub noreply address (audit item 7). Only
   this one commit is public.
6. **The checkout folder:** `<workspace>/mume3d` keeps its name (ADR 0192: folders stay until their own ticket).
   `docs/setup.md`'s clone line will then read `git clone .../$GAME.git` and create a folder `indemma/` by default.
   Settle whether new developers clone it as `mume3d/`.
