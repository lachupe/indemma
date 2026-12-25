---
id: "FEAT.363"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.363 — Map requests carry a screenshot of the player view (asked first in a popup)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Request

The user, 2026-11-27: map requests (`mrequest`) should carry a screenshot of what the player saw, with a popup asking whether a screenshot may be taken.

## Design (laptop coordinator, for the user's OK at review)

- Client (src/runtime/features/edit/mapedit_request.gd, finds_share.gd): on `mrequest TEXT`, a small popup: "Add a picture of this view to the request?" [Yes] [No] [Always] [Never] (the choice remembered in settings; Always/Never changeable in Settings > Data and logs). On Yes: grab the whole screen as shown, HUD windows, chat and log text included (FEAT.686, ADR 0438, 2026-12-20; this replaced "the 3D view only (no HUD windows, no chat/log text: privacy)"), at the moment the command was typed (before the popup is drawn), scale to at most 1920 px wide, encode WebP lossy q~80 (Image.save_webp_to_buffer), target <= 300 KB, hard cap 1 MB (lower the quality, then the size, until it fits).
- The outbox keeps the picture with its request until the upload succeeds (same as text).
- Worker (services/requests-worker): an R2 bucket for pictures; POST /v1/picture (or a picture part on the record) with the record id; MAX_BODY raised to ~1.1 MB for that route only; the existing per-install and daily limits stay; a picture is deleted with its record (done/reject).
- Intake (tools/finds.py pull/accept): downloads the picture beside the ticket into storage on arch (not git, e.g. storage/request-shots/MAPEDIT.N.webp) and writes its path into the ticket's captured context; verify_tickets shows it to the picture verifier as "the user's view" next to the after pictures.
- Tests: client smoke (popup choices, size cap, the HUD in the grab (FEAT.686; was: no HUD in the grab)), worker unit tests (size limit, delete with record), finds.py fake-Worker test.

## Numbers (2026-11-27)

1920x1080 WebP q80 ~150-280 KB; 2560x1440 ~280-500 KB. Today's limits: 300 records per install per day, 5,000 per day overall; R2 free tier 10 GB (~40,000 pictures) if the account is on the free plan (unchecked).

No bake. Client + Worker + intake tool.

## The user, 2026-11-27: the picture is an input, not a record

"the mapedit tickets are not storing the screenshots ... we can place them on one of the machines, preferably always arch, but mapedit should contain information after analysing the screenshots. The screenshots should be not needed anymore."

- At intake (`tools/finds.py pull`/`accept`), the picture is downloaded to arch only (storage/request-shots/, never git, never the laptop), and a picture reader (a model call, the same way other readings are made in tools/; cheap model, the user's credit) looks at it together with the request text and the captured context, and writes a section `## What the picture shows` into the ticket: what is drawn where (by side: north/east/south/west, near/far), what looks wrong against the request, which pieces/rooms it points at. That text must be enough to work the ticket without the picture.
- The picture may then be deleted; keep it at most 30 days on arch (a cleanup in the pull step), then gone. Nothing downstream (verify_tickets, workers) may depend on the file existing.
- Same rule applies to pictures the user pastes into sessions: the ticket carries the description, not the picture.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 42184d577 (2026-11-27) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Refresh 2026-12-22

On main since 2026-11-27: 42184d577 (old history, came over with the import aed458f614 of 2026-12-01). Two parts are unproven: that intake writes what the picture shows into the ticket, and that pictures are deleted after 30 days. Check those two, then an independent review.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
