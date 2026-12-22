---
id: "FIX.346"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.346 — Store pack push records changed .import hashes but copies none of the files
## Goal and scope

Release k's store push (2026-11-02 11:00:14, from the k worktree, store commit b2481990) recorded new sha256s for 43
`.import` files (39 in pack items, `assets/items/generated/*/v001.png.import`; 4 in texture_variants) in
`packs/items.json` and `packs/texture_variants.json`, but copied none of them ("0 copied in"): the store's files kept
their old contents, which every checkout has, so `tools/store.sh check` reported 43 "differ" everywhere until the
integrator re-pushed from a clean main worktree (store 9a524273, data/store.json e7f24cc4f).

The worktree's Godot import had rewritten those `.import` files. Owned paths: `tools/store_check.py` (`plan_packs`,
`send_pack`, `Sums`, the hard-linked restore around l.728).

Confirmed mechanism (not hard links; `.import` is in NO_LINK, and the store's tree shares no inode with a checkout):
the sums cache (`Sums`, keyed device:inode:size:mtime, shared by every worktree) returned another file's digest. A copy
keeps the source's mtime (`copy2`); the `.import` files of one tool run have the same size and the same mtime to the
nanosecond (store: Rustic_Bush_A and Rustic_Bush_D, 1020 bytes, 2026-10-24 01:19:01.660773418); a freed inode number is
reused (Godot renames a new file over the old one, a worktree is removed and made again). So a file's key matched an
entry made for a different file of the same size and mtime. The evidence is in the store's history: in b2481990 Bush_A
got Bush_D's old digest (6fb580...) and Bush_D a digest nobody had, and 9a524273 put the original digests back; the 43
"new" digests were stale-cache digests of other files, not new bytes. `send_pack` compared the same cache for the
store's file, so the wrong digests agreed, "0 copied in", and the manifest recorded digests no file in the store had.

Fix (tools/store_check.py): the `Sums` key adds the ctime (cannot be set from outside; a copy or a new inode always has a
new one; old keys have four fields and are simply not found, one rehash), and `send_pack` no longer trusts a cache at
all: a store file is skipped only if its bytes hash to the recorded digest, a copy is hashed before it is put in place,
and a file whose bytes are not the digest the push computed is named in a Stop before the manifest is written. Test:
tests/test_store_pack_push.py.

Decision: a worktree whose import differs from main's may push `.import` files (they travel in the packs on purpose);
the push now proves each digest from bytes, so it needs no exception (docs/manual/store-and-machine.md, Traps).

## Acceptance

- A pack push never records a digest for a file whose bytes the store does not then hold: it copies every file whose
  digest differs, or refuses with the paths (one rule in one place; no per-pack exception).
- A checkout file Godot rewrites can never change the store's copy (no shared inode between a checkout and the
  store's tree for files Godot writes, or a copy-on-pull for them).
- A contract test (python, made-up store and checkout in a temp dir) rewrites a pulled `.import` in place and shows the
  push copies it and the store's file and manifest agree.
- Decide (and write in docs/manual/store-and-machine.md) whether a worktree whose import differs from main's may push
  `.import` files at all.

## Validation

The new python test; `tools/store.sh check` OK on the main checkout after a release push from a worktree that ran an
import; `tools/quick_gate.sh --auto`.

## Decisions and evidence

Found by the integrator after release k (2026-11-02); diagnosis of "checkout = store files, manifests wrong" checked
byte by byte against mume3d-store's packs/items. Packs track `.import` on purpose (uids travel in them,
store_check.py module docstring), so stop-tracking is not the fix.

## Handoff / resume

Updated: 2026-11-02 CET
Commit: branch fix/fix346-store-pack-push
Implemented: ctime in the Sums key; send_pack hashes the store's files and its copies from bytes and refuses with the paths.
Validation: tests/test_store_pack_push.py (fails without the fix), tests/test_store_check.py, quick gate.
Next action: none.
Blockers / unverified: the first push after landing rehashes every pack file once (the sums keys changed).
