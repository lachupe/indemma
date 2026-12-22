---
id: "A.16"
kind: "feature"
status: "superseded"
priority: "P2"
area: "assets"
legacy_id: "A.16"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6085-6145"
closed: "2026-10-29"
---

# A.16 On the laptop: stamp the catalogues' sources, and take the store's scripts and prompts into git

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6085–6145

- **A.16 On the laptop: stamp the catalogues' sources, and take the store's scripts and prompts into git** (F H · U M · I H · C S)
  *the user, 2026-10-08: "Which catalogue paths do you mean? Why are they laptop only? How to fix this and block from
  happening?", then "For the props, we probably need some metadata instead, md5, name, time, relative path in the
  storage outside of repo. Add todo for the laptop, I'll tell it to fix it."* **For a session on the laptop (the
  ThinkPad, user `db`): only it has the files.** Done on the desktop that day (branch `store-paths`): the 74 sources of
  `data/props/meshy_kits/*.json` are records `{"path": <relative to the Meshy store>, "name": <file name>}` instead of
  `/home/db/...` strings; the tools find the stores beside the main checkout on any machine (`tools/store_paths.py`);
  `tests/test_store_paths.py` fails on a machine path in data or tools. What is left needs the store. Self-contained
  steps (docs/meshy.md, "On another machine", and docs/meshy-kits.md, "3. Catalogue", have the background):
  1. A worktree branch off main as CLAUDE.md says (`git worktree add .claude/worktrees/a16 -b a16 origin/main`), then
     `tools/store_paths.py`: all five folders must show without "(not here)" (meshy is `/home/db/mume/storage/meshy`).
  2. **Stamp.** `tools/meshy_kit/stamp_sources.py --dry`, read it, then `tools/meshy_kit/stamp_sources.py`. It adds
     `md5`, `time` (the file's modification time, UTC) and `bytes` to each record and touches nothing else. Expected
     last line: `74 sources ...: 74 stamped, 0 changed, 0 as recorded, 0 not here; 18 catalogues rewritten`. A
     `missing` line names a source that is not in the store any more: find the file (was it renamed, or kept under
     another job folder?) and correct the record's `path` and `name` by hand, or, if it is gone, leave it unstamped
     and say so in the commit; never invent a stamp. Run it once more: `0 catalogues rewritten`.
  3. **Check.** `python3 -m unittest tests.test_store_paths` (the records are well formed), and
     `git diff --stat data/props/meshy_kits/` shows only the 18 catalogues, one changed line per source.
     `python3 tools/meshy_kit/install.py data/props/meshy_kits/stairs-flights.json --no-blender --no-import` must
     leave that catalogue and `data/props/rules.json` unchanged (`data/props/imported_pieces.json` comes out with its
     pieces sorted by name, which main's file was not on 2026-10-08: restore it with `git checkout
     data/props/imported_pieces.json` in the worktree, or commit the sorted file as a change of its own).
  4. **The helper scripts, into git.** They live only in the store and the docs name them; they are code. Copy, do
     not move (the store keeps its copies until the docs point at the new ones):

         S="$(tools/store_paths.py meshy)"; T="$(tools/store_paths.py tripo)"
         cp "$S"/fit_box.py "$S"/bisect_mirror.py "$S"/mirror_front.py "$S"/turn_glb.py "$S"/render_views.py tools/meshy/
         cp "$S"/community-weapon-sheets/cut_tip.py "$S"/community-weapon-sheets/strip_normals.py tools/meshy/
         cp "$S"/single-wooden-stair/cut_above.py "$S"/tools/provenance_union.py tools/meshy/
         cp "$T"/stand_prop.py "$T"/sheet.py "$T"/anim_frames.py tools/tripo/

     A name that is not where this says (`find "$S" "$T" -maxdepth 3 -name '*.py'` lists every script there): take it
     from where it is, and take any other script that list shows and a doc or a provenance note names. In each, a
     `/home/db/...` literal becomes `store_paths.store('meshy')` (as `tools/meshy/meshy.py` does it) or an argument:
     `tests/test_store_paths.py` fails on one and its allowlist is not to grow.
  5. **The prompt files and notes, into git** (prompts are sources; the user asked for prompts beside the models):

         mkdir -p docs/meshy-prompts
         cp "$S"/HANDOVER.md docs/meshy-prompts/HANDOVER.md
         cp "$S"/elven-kit/PROMPTS.md docs/meshy-prompts/elven-kit-PROMPTS.md
         cp "$S"/elven-kit/PROMPTS-2.md docs/meshy-prompts/elven-kit-PROMPTS-2.md
         cp "$S"/moria-kit/PROMPTS.md docs/meshy-prompts/moria-kit-PROMPTS.md
         cp "$S"/moria-kit/WALL-PACK.md docs/meshy-prompts/moria-kit-WALL-PACK.md
         cp "$S"/shortlist-2026-10-07/SHORTLIST.md docs/meshy-prompts/SHORTLIST-2026-10-07.md

     and any other `PROMPTS*.md` the store has (`find "$S" -maxdepth 2 -name '*.md'`). Read each before adding it:
     **no API key or token may be in a committed file.**
  6. **Point the docs at the new places**: `grep -rn 'fit_box\|bisect_mirror\|mirror_front\|turn_glb\|render_views\|cut_tip\|strip_normals\|cut_above\|provenance_union\|stand_prop\|sheet.py\|anim_frames\|PROMPTS\|WALL-PACK\|SHORTLIST\|HANDOVER.md' docs tools/meshy/family.json .claude/skills assets/props/meshy-ways/README.md`
     and change `storage/meshy/<script>` to `tools/meshy/<script>` (and the Tripo three, and the prompt files); in
     docs/meshy.md, "On another machine", drop the paragraph "Still in the laptop's store only" and the note that no
     source is stamped. Provenance notes in `data/` that say where something was made stay as they are (history).
  7. `tools/quick_gate.sh`, commit by name (`git add data/props/meshy_kits/*.json tools/meshy/<each> tools/tripo/<each>
     docs/meshy-prompts docs/...`), the CHANGELOG entry in the commit body, hand the branch to the coordinator.
  **Also open, either machine:** the 40 tools that still spell a machine's folder (`tests/store_paths_allowlist.json`:
  mostly `--map` defaults of `/home/db/mume/adra.xml` or `/home/aza/mume/adra.xml`, and the readings' and perf
  stores) want one helper for the map and `storage/readings` as `tools/store_paths.py` is for these; the list only
  goes down. And `data/images/library.json`'s 115 `kept_at` lines are the laptop's absolute paths, kept as a record
  of where each picture's other copy lay (no tool reads them; `img.py` writes new ones as `storage/meshy/JOB/image.png`):
  rewriting them means rewriting the store's own records on the laptop, then `img.py index`.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
