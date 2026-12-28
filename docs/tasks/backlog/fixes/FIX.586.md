---
id: "FIX.586"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
landed: "4301000a2cb9 2026-12-25"
landed_work: "9848fd8bfc68"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "64533715d5b3", "verdict": "land", "check": ["foliage_level_smoke"], "remaining": "hedges only: the rocks' dark tone far off is unchanged", "source": "storage/topics/bugfixing-1224b/review-independent-586.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "4301000a2cb9 2026-12-25"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.586 — Black specks scattered over open land far off (Bree 117098, Hobbiton 2492, zoom 140-300)

## Goal and scope

Found by the coordinator's distance-dial check, 2026-11-20 (main d7ac56611): tiny near-black bits scattered over open land
at zoom 140-300, not trees; probably small dressing or tufts drawn black far off. Also in FEAT.319's after7 pictures.
Pictures on arch: the sibling storage/check294/woods/117098-z170.png, storage/check294/sides/117098-far.png, storage/check294/replica/c-zoom170.png.
Find the class first (which pieces, which material or LOD path turns them black), fix at the source.

## Additional visual evidence, 2026-12-15

The [live atlas comparison](../../../plan/living-atlas.md#first-live-terrain-trial) shows concentrated near-black specks around Bree and Rivendell at much greater distance. Compare `<storage>/visuals-poc/atlas626/world1/before.png` against `paint.png` (117097 at 1700), and `ridge-before.png` against `ridge-after.png` (7058 at 1550). Both Off images already show them. Check the original 140–300 range and the new range with each drawing layer isolated before deciding whether they share a cause. Keep normal shadow and discovery behaviour in the control.

## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation
Named checks: a new test: test_far_dressing_not_black.py (to be written by the fix: no far-LOD piece material renders darker than its near material).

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

## Capture

Capture rooms: 117098, 2492
Capture views: far
Look from the south over open land.
## State note (2026-12-17, old bugs batch 9)

Still present: the 2026-12-15 atlas trial (FEAT.626) shows the specks around Bree with the atlas off too
(storage/visuals-poc/atlas626/world1/before.png). Next step stays the ticket's: captures with each drawing layer isolated at
zoom 170 and at the atlas distance, to name the class; a worker without captures cannot.

## Independent review 2026-12-25 · 64533715d5b3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 64533715d5b3
- verdict: land
- check: foliage_level_smoke
- remaining: hedges only: the rocks' dark tone far off is unchanged
- source: storage/topics/bugfixing-1224b/review-independent-586.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
