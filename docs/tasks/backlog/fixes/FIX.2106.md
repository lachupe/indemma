---
id: "FIX.2106"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Releases on GitHub and IPv4 fallback"
verification: {"test": "https_dialer_smoke passes: a silent first address is passed over and TLS holds by address"}
topic_plan: "self"
fast_check: "https_dialer_smoke, test_https_clients.py"
deep_check: "launcher_install_smoke, launcher_http_smoke, finds_share_smoke"
stage: "handed-over"
branch: "fix/2106-ipv4-fallback@8a55f714a8"
worktree: "mume3d-fix2106"
stage_note: "land first; FEAT.835 is stacked on it"
assignment: {"session": "acf3796b-e228-469c-b4e6-78fcaff99d1f", "name": "Releases on GitHub and IPv4 fallback", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-fix2106", "branch": "fix/2106-ipv4-fallback@8a55f714a8", "started": "2026-12-27T17:21:12Z"}
implementers: ["IPv4 fallback", "IPv4 fallback session", "Releases on GitHub and IPv4 fallback", "acf3796b-e228-469c-b4e6-78fcaff99d1f"]
review: {"reviewer": "Opus review agent", "model": "opus", "day": "2026-12-27", "sha": "0740d6421f57", "verdict": "land", "check": ["https_dialer_smoke"], "source": "2026-12-27: merge with main e741f3eda2 checked, land", "topic": {}, "recorded_by": "acf3796b-e228-469c-b4e6-78fcaff99d1f"}
---

# FIX.2106 — Launcher and reports cannot reach Cloudflare when a player's IPv6 is broken: connect over IPv4 too
## Goal and scope

Request: the user, 2026-12-27 (quoted under "Report and cause").
Outcome: every HTTPS client of the game and launcher reaches its host over IPv4 when the IPv6 connection is silently dropped. One connector, `HttpsDialer`, for the launcher source and finds/map-edit upload. Not: a change of hosts or of what is uploaded.
Constraints: ADR 0207 (signed manifests), ADR 0475.

## Acceptance

- A silent first address does not stop a download or a report: the next family is tried within a fraction of a second.
- TLS still checks the certificate against the host name, and the request names the host.
- A new direct HTTPClient or HTTPRequest under `src` that does not use the dialer fails a test.

## Validation

Fast: `https_dialer_smoke`, `test_https_clients.py`. Deeper: `launcher_http_smoke`, `finds_share_smoke`, `launcher_install_smoke`, and a live probe of 2026-12-27 on the rented machine: Cloudflare dialled by IPv4 with the name override answered HTTP 200, without it the TLS handshake failed. A machine with a really broken IPv6 has not run it.

## Decisions and evidence

A launcher already installed (0.3.0, 0.4.x) does not have the fix and stops when it cannot read the update server, so a player with broken IPv6 downloads the new launcher from the release once. The release notes must say so.

## Handoff / resume

Updated: 2026-12-27
Implemented: `src/runtime/core/https_dialer.gd`, used by `launcher_http_source.gd` and `finds_share.gd`.
Next action: land, then publish a release holding it.
Blockers / unverified: no run on a really broken IPv6 line.

## Report and cause, 2026-12-27

The user: "the launcher can't reach your update server from here, so it only gets 0.3.0. my ipv6 to it is broken, so maybe it never tries ipv4? got 0.4.3 by downloading the files directly" and "This is not only the launcher, but also reports. Why do we use IP6 only? can we add fallback to ip4 or is there none?". The hosts have both A and AAAA records. Godot 4.7.2 http_client_tcp.cpp tries the next resolved address only after TCP reports an error; a silently dropped IPv6 connect outlasts the launcher's 5 s answer limit (launcher_http_source.gd) and the finds upload's 30 s limit (finds_share.gd). Read from code, not reproduced. A way: resolve IPv4, dial the address, send Host and set TLSOptions.client(null, host) for SNI and the certificate name; fall back to the name.

## Independent review 2026-12-27 · cb3af54e78be · Opus review agent

- reviewer: Opus review agent
- model: opus
- day: 2026-12-27
- sha: cb3af54e78be
- verdict: land
- check: https_dialer_smoke
- source: 2026-12-27 review of fix/2106-ipv4-fallback: dialing, TLS name, Host, finds_share and export read, no fault; land if the gate and https_dialer_smoke pass
- recorded_by: acf3796b-e228-469c-b4e6-78fcaff99d1f

## Independent review 2026-12-27 · 8a55f714a857 · Opus review agent

- reviewer: Opus review agent
- model: opus
- day: 2026-12-27
- sha: 8a55f714a857
- verdict: land
- check: https_dialer_smoke
- source: 2026-12-27: test-only change since cb3af54 (sleeper wait, tiers line), land
- recorded_by: acf3796b-e228-469c-b4e6-78fcaff99d1f

## Independent review 2026-12-27 · 0740d6421f57 · Opus review agent

- reviewer: Opus review agent
- model: opus
- day: 2026-12-27
- sha: 0740d6421f57
- verdict: land
- check: https_dialer_smoke
- source: 2026-12-27: merge with main e741f3eda2 checked, land
- recorded_by: acf3796b-e228-469c-b4e6-78fcaff99d1f
