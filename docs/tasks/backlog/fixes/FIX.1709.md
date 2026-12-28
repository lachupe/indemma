---
id: "FIX.1709"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The named band fields and counters are gone and nothing reads them"}
topic_plan: "self"
fast_check: "search for the removed names"
deep_check: "quick gate"
landed: "577fecbdb1b5 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "b32136880b8d", "verdict": "land", "check": ["tile_store_smoke", "native_fallback_smoke"], "remaining": "tile_store_smoke must fail when the native library does not load (in work)", "source": "storage/topics/bugfixing-1224b/review-independent-1742.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "577fecbdb1b5 2026-12-26"}
implementers: ["945cc9a8-eb81-5f35-9327-70f9596533ec", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1709 — Band code left after FIX.1703: the native twin and its parity test, and four counters nothing writes
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance
- RoomPlans.missed_bands, bands_at_once, MapRoomView.band_depths and band_ends are gone and nothing reads them.
- The native band twin goes only if the native library can be built and checked; otherwise it stays listed in the ticket.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Finding 2026-12-25

Left on purpose by FIX.1703 (the script-side band builder is gone). 1. The native twin band_body with NativeBands, BandGrowth, SideKindBands, BandKit, NativeBandConfig, BandBodies, RoomPlans.native, PlanJob.native_body and tests/native_bands_smoke.gd: nothing in the game asks for a band any more; removing them needs a native library build. 2. RoomPlans.missed_bands and bands_at_once are always 0; readers: tests/reach_preload_smoke.gd, tools/reach_probe.gd, tools/room_fingerprint.gd. Drop after FIX.1497 has landed. 3. MapRoomView.band_depths and band_ends are never written; readers: room_fingerprint and terrain_smoke. Check every reader again first. Source: <storage>/topics/bugfixing-1224b/1703-findings.md and review-independent-1703.md

## Independent review 2026-12-25 · 24ee017a15 · review-five-1225 sonnet reviewer

- reviewer: review-five-1225 sonnet reviewer
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: 24ee017a15
- verdict: land
- remaining: native and GDScript band code; docs/current/world-streaming.md:283
- source: storage/verify-queue/review-five-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Independent review 2026-12-25 · b32136880b8d · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: b32136880b8d
- verdict: land
- check: tile_store_smoke, native_fallback_smoke
- remaining: tile_store_smoke must fail when the native library does not load (in work)
- source: storage/topics/bugfixing-1224b/review-independent-1742.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
