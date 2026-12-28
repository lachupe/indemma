---
id: "FEAT.820"
kind: "feature"
status: "open"
priority: "P1"
track: "Hardening"
area: "feature"
renamed_from: []
owner: "Live-session-bugs"
verification: {"scenario": "The same word inside and outside speech is distinguishable without losing nested tags"}
topic_plan: "self"
fast_check: "Enumerate full XML vocabulary and unknown tags through tracker and frontend"
deep_check: "Repeated identical text, multiline chunks, Unicode, quiet replies, watch lines, truncation and reset through both transports"
stage: "in-progress"
branch: "feat/xml-ranges-820-1227"
worktree: "libs-xml-ranges-820"
assignment: {"session": "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "name": "Live-session-bugs", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "libs-xml-ranges-820", "branch": "feat/xml-ranges-820-1227", "started": "2026-12-27T22:39:43Z"}
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Live-session-bugs", "xml"]
review: {"reviewer": "hardening-review-libs", "model": "claude-opus-5-6", "day": "2026-12-28", "sha": "indemma-libs:2c52108e6fa8", "verdict": "land", "check": ["indemma-libs:TestXmlElements", "indemma-libs:TestMumeCore", "indemma-libs:TestLineEngine"], "remaining": "no rule or script uses the ranges yet; the MMapper GUI sends none", "source": "<storage>/readings/hardening-five-1227/review-libs-1228.md", "topic": {}, "recorded_by": "1d3cc1f5-008d-4257-be83-b46dd4ebb562"}
---

# FEAT.820 — Verify XML coverage and carry exact tag ranges into line rules

## Goal and scope

User, 2026-12-27

> Lets just make sure we produce gmcp for everything in xml?

Keep the intermediate protocol and test every XML tag, nested and unknown elements. Preserve one tree per outer element. Provide unambiguous per-occurrence context to the line engine.

## Acceptance

- Check every tag with attributes and children from tracker to MMapper.Xml.Element. Document session wrappers, synthetic elements, suppressed private text and limits. Examine watch-room early return after tracker.take().
- Repeated text inside and outside speech must resolve to the right occurrence while streaming. Respect split chunks, multiline text, Unicode, ANSI, truncation, reset and unknown tags. Do not recover positions by searching strings.

## Validation

XmlElementTracker, FrontendMessagesXml, XmlStream and LineEngine. Exercise TestXmlElements, TestMumeCore and TestLineEngine. See checks above.

## Decisions and evidence

The current tree includes attributes, text, children and categories. Description spans and origin ranges do not locate arbitrary XML occurrences. [Measurements](https://github.com/Khazdul/webcockpit/blob/4032ca4e1eb74214618bce5b43ce81633968a09a/docs/stages/77-character-pane.md#L911)

## Handoff / resume

Source comparison and refinement, 2026-12-27.

## Evidence from refinement, 2026-12-27

Probe into the shared core based on b38058c. All 39 known names plus an unknown name passed tracker to serializer with a nested unknown child, attribute and repeated words. Feeding split bytes through MumeCore produced 39 of 40. Closing xml cleared the tree before take(). A watched object produced Terminal.Output and Log.Line only. Preserve the remote scope, including for old clients. Byte origins identify the chunk, not which repeated word was tagged.

## Independent review 2026-12-27 · indemma-libs:f6dda0226d77 · reviewlibs

- reviewer: reviewlibs
- model: Codex high
- day: 2026-12-27
- sha: indemma-libs:f6dda0226d77
- verdict: land
- check: indemma-libs:TestMumeCore, indemma-libs:TestXmlElements
- remaining: Exact occurrence mapping for script lines and the separate MMapper GUI host remain outside embedded transport.
- source: <storage>/readings/indemma-info/review-libs.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

## Note 2026-12-27

Combined local core feat/819-820-protocol @ 5bc51487dc1a1dc4370412424b51f66657c24213 passed 7/7 CTests in storage/readings/indemma-info/combined.log. Pair with feat/816-character. No live or packaged check. Standalone GUI and exact script offsets remain outside this embedded pass.

## Note 2026-12-27

Embedded work sent to coordinator with FIX.2093 on indemma-libs fix/2093-stat @ 526ff3af5f3999fed2b8e8aac7dba7e2888c481d, CTest 7/7. Exact script occurrence ranges and separate GUI parser remain open.

## Independent review 2026-12-28 · indemma-libs:6934a497da3f · hardening-review

- reviewer: hardening-review
- model: claude-opus-5-6
- day: 2026-12-28
- sha: indemma-libs:6934a497da3f
- verdict: land
- check: indemma-libs:TestXmlElements, indemma-libs:TestMumeCore, indemma-libs:TestLineEngine
- remaining: no rule or script uses the ranges yet; MMapper GUI sends none
- source: <storage>/readings/hardening-five-1227/review-820.md
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562

## Independent review 2026-12-28 · indemma-libs:2c52108e6fa8 · hardening-review-libs

- reviewer: hardening-review-libs
- model: claude-opus-5-6
- day: 2026-12-28
- sha: indemma-libs:2c52108e6fa8
- verdict: land
- check: indemma-libs:TestXmlElements, indemma-libs:TestMumeCore, indemma-libs:TestLineEngine
- remaining: no rule or script uses the ranges yet; the MMapper GUI sends none
- source: <storage>/readings/hardening-five-1227/review-libs-1228.md
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562
