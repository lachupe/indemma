---
id: "FIX.723"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.723 — A worktree's setup takes a new store pack from a main checkout that has not pulled it (emaceart, 0 of 431)
## Goal and scope

After feat/emaceart-store-pack landed (5b8d8a44d, the town pack is now the store pack `emaceart`), the next landing's
quick gate stopped NOT READY: "pack emaceart (0 of 431 files)". A worktree's setup takes store files from the main
checkout (tools/worktree_setup.sh, `tools/store.sh pull --local`), and the main checkout had not pulled the new pack:
it still held the 4 old free files. The Coordinator ran `tools/store.sh pull` there and every worktree was fine. The
trap stays for any machine whose main checkout lags the store record (the laptop, testers): a new or changed pack
reaches a worktree only after someone pulls in the main checkout. Owned: tools/worktree_setup.sh, tools/sync_checkout.sh,
tools/store.sh.

## Acceptance

- A worktree whose data/store.json names a pack the main checkout lacks (or holds at another version) gets the pack
  without a manual pull in the main checkout, or stops with one line that names the pack and the one command to run.
- No hard link is made to a main-checkout file of another version.

## Validation

A worktree on a branch with a store pack the main checkout has not pulled: tools/worktree_setup.sh, then
`tools/worktree_setup.sh --check` (exit 0) and `tools/store.sh check`.

## Decisions and evidence

- 2026-11-30, the Coordinator: the gate's NOT READY line after 5b8d8a44d; fixed by hand with `tools/store.sh pull` in
  ~/mume/indemma (431 files).
- The cause: 21 worktrees made before the pack moved into the store still held the old link assets/emaceart -> the main
  checkout's folder (the old tools/worktree_setup.sh made it). pull_packs() already falls back to the store checkout's
  copy, but it wrote each file through that link into the main checkout's folder, and the readiness count did not
  follow the link (0 of 431; the count's `find -L` landed separately as fix/worktree-count-symlink).
- The fix: tools/store_check.py unlink_pack_links() takes away a pack folder that is a link (the link only, never its
  target) before a pull writes, for every pack. tests/test_store_check.py PackFolderLinks.

## Handoff / resume

Updated: 2026-11-30 CET
Commit: fix/store-pack-folder-link-723
Implemented: unlink_pack_links() in pull_packs()
Validation: tests.test_store_check; quick gate
Next action: after landing, an old worktree's tools/worktree_setup.sh takes its assets/emaceart link away and fills a real folder
Blockers / unverified: none
Closed/marked by the wide round 2026-12-03: tools/store_check.py unlink_pack_links() :808, called :976; tests/test_store_check.py passes on arch 2026-12-03; tool-only (ADR 0222). Status done.

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: a store/worktree-setup tooling ticket with no visible effect; room 431 is the file count from the title ('0 of 431'), so the shots of an open field with a ruined shack show an unrelated room.

Look at: tests.test_store_check and an old worktree's tools/worktree_setup.sh replacing its assets/emaceart link with a real folder

Pictures:

## Closed 2026-12-11 (Track C triage)

tools/store_check.py unlink_pack_links() (line 833) takes away a pack folder that is a symbolic link into another checkout, which is the described fix; tests.test_store_check passes (76 tests). Tools-only (ADR 0222).
