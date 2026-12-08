---
id: "FEAT.558"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "7ff9459868f2 2026-12-08"
asked_user: "2026-12-08 7ff9459868f2 e3d724cb79c0866d the user decided 2026-12-08 evening: \"I can refresh the page, no need to wait for pictures.\""
stage: "user"
branch: "claude/feat-release-notes-ec44a5"
---

# FEAT.558 — Release notes (What's new) shown by the launcher while it updates
## Goal and scope

The user, 2026-12-08: "Build it, changes may be taken from the commit messages and tickets, but they should be adjusted once by you - not just plain tickets wording, but text accessible by most people with different background. Structure. Info with main topics + 'some small changes and bugfixes'. And then section with more detailed explanation and exact list of things fixed, thought everything in plain english. In the end a section with mapedits closed in this iteration, praising main contributors."

A "What's new" text per release, shown by the launcher on the update screen and while it downloads.

- One file per release: `data/release-notes/` file for the version (front matter `release: "X.Y.Z"`, then simple markdown). Sections: `## The main changes` (a short list ending in "and some small changes and bug fixes"), `## In more detail` (a plain explanation per topic and the list of what was fixed), `## Thank you` (map edits and reports closed in the release, the people who reported them, the main contributors). Plain words; no ticket numbers in what players read (they go in `<!-- comments -->`, which are cut).
- `tools/release/notes.py draft X.Y.Z` writes the skeleton from the CHANGELOG lines and the tickets closed since the last tag (a person rewrites it once); `check` refuses a missing file, the `<!-- DRAFT -->` marker, a TODO, a missing section, a ticket number in the text; `bake` writes the text the manifest carries. `build.sh --release=X.Y.Z` runs the check first, so a release without finished notes does not build.
- The text rides in the signed manifest (`notes`; the delta manifest carries the new release's): no new download, signed with it. `ReleaseManifest.notes` reads it, `LauncherPlan.release_notes` picks the delta's over the base's, `LauncherRun.notes` keeps it while a release is offered, downloading or just installed, `LauncherNotes.to_bbcode` and a scrolling RichTextLabel in `LauncherWindow` show it.

Fact and owner: new: release.notes (owner tools/release/notes.py:problems; the launcher only displays what the manifest carries). ADR 0296.

## Acceptance

- `tools/release/build.sh --release=X.Y.Z` stops at once when `data/release-notes/X.Y.Z.md` is missing, still a draft, or breaks the rules above (tests/test_release_notes.py).
- A delta and a base manifest carry `notes`; the launcher shows them when a release is offered, while it downloads and after it installed (tests/launcher_install_smoke.gd: the plan's notes; the window panel is judged in a picture by the user).
- Privacy: no character name or install id in a notes file unless the player opted in (FEAT.559).

## Validation

tests/test_release_notes.py, tests/launcher_install_smoke.gd; `tools/quick_gate.sh` and `tools/handover_check.sh` on the test machine.

## Decisions and evidence

Where the text lives: in the signed manifest, not a separate file, because the launcher already fetches and verifies the manifest, and a text needing its own download could be tampered with or missing while the update goes on. The coordinator writes the final text of each release from the landed changes; the draft is input only.

## Handoff / resume

Updated: 2026-12-08
Implemented: the format, notes.py, packer/delta/build.sh wiring, the launcher panel.
Next action: the coordinator writes data/release-notes/<release>.md for the evening's delta and looks at the launcher panel once.
Blockers / unverified: the panel's look is not seen (no Godot on the edit machine).
