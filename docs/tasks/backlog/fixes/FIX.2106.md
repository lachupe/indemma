---
id: "FIX.2106"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2106 — Launcher and reports cannot reach Cloudflare when a player's IPv6 is broken: connect over IPv4 too
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Report and cause, 2026-12-27

The user: "the launcher can't reach your update server from here, so it only gets 0.3.0. my ipv6 to it is broken, so maybe it never tries ipv4? got 0.4.3 by downloading the files directly" and "This is not only the launcher, but also reports. Why do we use IP6 only? can we add fallback to ip4 or is there none?". The hosts have both A and AAAA records. Godot 4.7.2 http_client_tcp.cpp tries the next resolved address only after TCP reports an error; a silently dropped IPv6 connect outlasts the launcher's 5 s answer limit (launcher_http_source.gd) and the finds upload's 30 s limit (finds_share.gd). Read from code, not reproduced. A way: resolve IPv4, dial the address, send Host and set TLSOptions.client(null, host) for SNI and the certificate name; fall back to the name.
