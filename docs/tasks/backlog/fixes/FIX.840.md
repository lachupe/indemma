---
id: "FIX.840"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "a wrong answer leaves no stuck outbox"}
topic_plan: "self"
fast_check: "net fuzz smoke"
deep_check: "architecture_smoke net_edge"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "801e316c5f78 2026-12-25"
landed_work: "b6d2e23d3220"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "b6d2e23d32", "verdict": "land", "check": ["net_fuzz_smoke", "finds_share_smoke"], "remaining": "the link-probe half, waits for FEAT.466", "source": "storage/topics/bugfixing-1224b/review-independent-840.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "801e316c5f78 2026-12-25"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.840 — Link edge: finds-upload and link-probe answers behind a decoder (audit C and E4)
## Goal and scope

The user, 2026-12-03 (exact words): "Network has to run flawlessly. No unknown kind of message should be able to shake and break the engine, the game and the renderer" (ADR 0223). Audit: <storage>/net-robust-1203/AUDIT.md, findings C1-C3 and E4.

Parent: FEAT.471 (the net_edge forbid: no network parsing outside the decoders).

The finds-upload channel (FindsShare, src/runtime/features/finds_share.gd: the Worker's answers, `accepted + duplicate`
on a non-Array leaves the outbox re-sent forever; JSON.parse_string noise; no body_size_limit) and the link-probe channel
(LinkQuality, `float(fields["rttMs"])`, `bool(fields.get("lost"))` on the probe's fields) are not behind a decoder.
Each gets one typed reader at its edge (TypedRead-based), and the net_edge forbid allows only those. Ticket only: not
fixed in fix/net-fuzz-470.

Fact and owner: link-package-valid (the channel's decoder as its owner, to be named).

## Acceptance

- A Worker answer or probe result of any shape prints no script error and leaves no stuck outbox.

## Validation

the net fuzz smoke extended to both channels; architecture_smoke's net_edge rule.

## Decisions and evidence

- Filed 2026-12-03 from the network audit; parent FEAT.471 by the coordinator's word.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: after FIX.822 (FindsShare's reader) and FEAT.466 (the link probe)
Blockers / unverified: none

## Refresh 2026-12-22

The upload half can start: FIX.822 (one reader for the uploads Worker's answers) is done, f689d03870. Only the link-probe half still waits for FEAT.466 (link quality), whose branch has not landed.

## Judged 2026-12-25 by the session that ran the worker

Bugfixing read the whole diff of b6d2e23d32 and would land it. Upload half only: a 2xx answer without ok:true now takes nothing from the outbox and waits; a refusal reason is cut at 200 characters; architecture_smoke's net_edge rule; the net fuzz covers records, picture and registration answers. The live Worker says ok on every success: FIX.822's live evidence of 2026-12-03 shows the version that writes ok into each answer is deployed. Still open here: the link-probe half (rttMs, lost), whose code is not on main; it comes with FEAT.466 and must go behind a TypedRead reader there. So this ticket must not close with this landing, although the commit says Fixes. An independent review is still missing; the record tool refuses this session. No bake.

## Independent review 2026-12-25 · b6d2e23d32 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: b6d2e23d32
- verdict: land
- check: net_fuzz_smoke, finds_share_smoke
- remaining: the link-probe half, waits for FEAT.466
- source: storage/topics/bugfixing-1224b/review-independent-840.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
