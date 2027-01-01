---
id: "FIX.2446"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "After a headless import in a fresh worktree the two mural import files are unchanged"}
topic_plan: "self"
fast_check: "one import on the rented machine"
deep_check: "store check after the import"
landed: "1e1121977053 2027-01-01"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "independent reviewer of review 391", "day": "2027-01-01", "sha": "1e11219770", "verdict": "land", "check": ["murals_smoke"], "remaining": "Review 391 did not run the check; the rooms show the pictures only after the next bake.", "source": "<storage>/topics/bugfixing-1230/review-391.md", "landed": "1e1121977053 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2446 — Every Godot run rewrites the settings files of two mural pictures, and the store check then refuses the hand-over
## Goal and scope

Request: found 2026-12-30 while handing over MAPEDIT.1813, not asked by the user.
The store's `assets/murals/east-temple-floor-flags.jpg.import` and `east-temple-floor-panels.jpg.import` ask for lossy compression
(`compress/mode=1`) but record the results of video-memory compression (`path.s3tc`, `vram_texture: true`). Godot sees that they do not agree and
writes them anew at each import, so `tools/store.sh check` says NOT OK and `tools/handover_check.sh` refuses until `tools/store.sh pull`.
Outcome: the two files say one thing, and stay as the store has them after an import.
Depends on: none.
Constraints: which compression is meant is a question of how the floor looks; ask who made the pictures before changing the mode.

Fact and owner: none; the files belong to the store's pack `murals`.

## Acceptance

- After `./run.sh --headless --import` in a fresh worktree `tools/store.sh check` is OK.

## Validation

Not routed yet. The import and the check above.

## Decisions and evidence

- Seen in the worktree mume3d-edhil-workshops at 5a45d561bf, before and after the gate; a pull puts the store's files back until the next run.

## Handoff / resume

Updated: 2026-12-30
Commit: none
Implemented: nothing
Validation: none
Next action: settle the compression, import once, push the two files to the store
Blockers / unverified: none

## Note 2026-12-31

31 Dec: prepared, not pushed. An import writes the two files as compress/mode=1 lossy with a plain .ctex (what the player sees today). Proven on the rented machine: the prepared files stay unchanged over two imports. Prepared files: Bugfixing topic folder 1230, w3-murals. Open: store push of pack murals, the data/store.json commit, then store.sh check.

## Note 2026-12-31

31 Dec: the two import files are prepared and proven (<storage>/topics/bugfixing-1230/w3-murals, run fix-tools-small-1231-1231-002701-3292267). The murals pack is not pushed yet on purpose: it changes data/store.json, and the rented machine would then refuse the client bundle's runs. Push on a branch of its own after the bundle's gate.

## Independent review 2027-01-01 · 1e11219770 · independent reviewer of review 391

- reviewer: independent reviewer of review 391
- day: 2027-01-01
- sha: 1e11219770
- verdict: land
- check: murals_smoke
- remaining: Review 391 did not run the check; the rooms show the pictures only after the next bake.
- source: <storage>/topics/bugfixing-1230/review-391.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
