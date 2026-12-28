"""The status board as a page (FEAT.583): the blocks of tools/status_board.py in a browser, in tabs (tickets and
machines first; acceptance, communication, landings, tracks and topics), where the user accepts tickets and sends
messages as the user through tools/status_messages.py.

    tools/status.py page [--port=N] [--bind=ADDRESS] [--rows=N]    serve it (default 127.0.0.1:8583)
    tools/status.py page --out=FILE                                 write it once
"""
import datetime
import status_post
import hashlib
import html
import http.client
import http.server
import ipaddress
import json
import re
import secrets
import threading
import time
import urllib.parse

import agent_efficiency
import status_accept
import status_board
import status_landings
import status_work
import status_worker_ui
import status_reports
import ticket_ids
import status_workers
import status_topic
import status_run_records
import status_runs
import status_messages
import status_play
import status_priority
import status_store
import status_transcript
import status_usage
import status_overview
import status_machine
import verification_routes

PORT = 8583
BIND = "127.0.0.1"
FRESH_SECONDS = 60
RELOAD_SECONDS = 15
LIVE_SECONDS = 5
STALL_MINUTES = 3
THREADS_SHOWN = 15
LONG_TEXT = 220
REPLIES_SHOWN = 2
OLDER_PAGE = 30
MAX_TEXT = 4000
MAX_BODY = 20000
MAX_IDS = 500
LAYOUT_EDITOR_PORT = 8765
LAYOUT_EDITOR_START_SECONDS = 5.0
LAYOUT_EDITOR_LOCK = threading.Lock()
IDENT = re.compile(r"[A-Za-z0-9._?-]{1,64}")
NAME = re.compile(r"[^\x00-\x1f\x7f]{1,80}")
STAGES = [stage for stage in status_board.COLUMNS[1:-1] if stage != "assigned"]
PHASES = {"in progress": ("in-progress",), "handed over": ("handed-over",), "in a landing": ("package", "baking"),
          "landed, to verify": ("shots", "live"), "for the user's look": ("user",)}
FLIGHT_DAYS = 14
STYLE = """
:root { color-scheme: light dark; --plane: #eef2f6; --surface: #fff; --ink: #172436; --muted: #4a5a70;
  --line: #d6dfeb; --wash: #f5f8fc; --action: #1857a8; --action-bg: #edf5ff; --warn: #a43828;
  --urgent: #925009; --urgent-bg: #fff7e7; --idle: #9aa8b8; --done: #227650;
  --s0: #b86915; --s1: #0e7c86; --s2: #2464bb; --s3: #7753ae; --s4: #207d77; --assigned: #6b4fa0; }
@media (prefers-color-scheme: dark) { :root { --plane: #101923; --surface: #182332; --ink: #edf3fa;
  --muted: #b0bed1; --line: #36465c; --wash: #202e40; --action: #95c2ff; --action-bg: #203854;
  --warn: #ffaba0; --urgent: #ffc078; --urgent-bg: #3e2e20; --idle: #77889e; --done: #6fd1a2;
  --s0: #e6a558; --s1: #5cc4cf; --s2: #76aefb; --s3: #ba9aea; --s4: #66c8bc; --assigned: #c0a3ff; } }
* { box-sizing: border-box; }
body { margin: 0; background: var(--plane); color: var(--ink); font: 14px/1.5 system-ui, sans-serif; }
.topic-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 22rem), 1fr)); gap: .75rem; }
.topic-card { position:relative; }
.topic-card:has(.open-topic:hover), .topic-card:focus-within { border-color:var(--action); background:var(--wash); }
.open-topic { text-decoration:none; }
.open-topic::after { content:""; position:absolute; inset:0; }
.topic-card details, .topic-signal a { position:relative; }
.topic-jumps {display:flex;flex-wrap:wrap;gap:.55rem 1rem;margin:1rem 0}
.topic-jumps>* {padding:.4rem .65rem;background:var(--wash);border-radius:.5rem}
.topic-signal {margin:.45rem 0;overflow-wrap:anywhere}
.topic-grid + .topic-grid {margin-top:.75rem}
.state-decision {background:var(--urgent-bg);color:var(--urgent)}
.state-queued,.state-waiting {color:var(--action);background:var(--action-bg)}
.topic-focus { overflow-wrap:anywhere; }
.topic-focus h2 { font-size:clamp(1.45rem,3vw,2.1rem); margin:.5rem 0; outline:none; }
.topic-metrics { display:grid; grid-template-columns:repeat(auto-fit,minmax(7rem,1fr)); gap:.45rem; }
.topic-metrics > * { text-decoration:none; padding:.65rem .85rem; background:var(--wash); border-radius:6px; color:var(--muted); }
.topic-metrics strong { display:block; font-size:1.45rem; color:var(--ink); }
.topic-metrics > :first-child strong, .history-key { color:var(--action); }
.topic-metrics > :last-child strong { color:var(--done); }
.effort { padding-block:.8rem; border-block:1px solid var(--line); margin-block:1rem; }
.topic-metrics a:hover { outline:1px solid var(--action); }
.topic-metrics { margin-bottom:.8rem; }
.topic-group { scroll-margin-top:9rem; }
.topic-group h3 { grid-column:1/-1; }
.topic-row .prio { max-width:100%; flex-wrap:wrap; gap:.2rem; }
.topic-row .prio button { min-width:1.9rem; min-height:2rem; }
.topic-group { padding:.45rem .7rem; background:var(--wash); margin:.8rem 0 0; }
.topic-row, .topic-group { display:grid; align-items:center; gap:1rem; padding:.75rem; border-bottom:1px solid var(--line);
  grid-template-columns:minmax(0,1.6fr) 9rem 8rem; scroll-margin-top:10rem; }
.topic-row:target { background:var(--action-bg); outline:2px solid var(--action); }
.topic-row small { color:var(--muted); font-variant-numeric:tabular-nums; }
.requires { margin-top:.3rem; font-size:.86rem; }
.tl { margin:1rem 0; }
.tl-legend { display:flex; flex-wrap:wrap; gap:.3rem 1rem; margin:.4rem 0; color:var(--muted); font-size:.82rem; }
.tl-key { display:inline-flex; align-items:center; gap:.3rem; }
.tl-key i { position:static; display:inline-block; width:1.1rem; height:.7rem; }
.tl-radio { position:absolute; opacity:0; pointer-events:none; }
.tl-switch label { display:inline-block; padding:.25rem .7rem; margin-right:.3rem; border:1px solid var(--line); border-radius:999px; cursor:pointer; color:var(--muted); }
.tl-radio:checked + label { background:var(--action-bg); color:var(--action); border-color:var(--action); }
.tl-radio:focus-visible + label { outline:2px solid var(--action); }
.tl-view-14, .tl-pick-14:checked ~ .tl-view-3 { display:none; }
.tl-pick-14:checked ~ .tl-view-14 { display:block; }
.tl-row { display:grid; grid-template-columns:minmax(10rem,17rem) minmax(0,1fr) minmax(9rem,15rem); gap:.8rem; align-items:center; padding:.3rem 0; border-bottom:1px solid var(--line); }
.tl-title { display:-webkit-box; -webkit-line-clamp:2; line-clamp:2; -webkit-box-orient:vertical; overflow:hidden; font-size:.92rem; }
.tl-name { min-width:0; }
.tl-id { color:var(--muted); font-size:.72rem; white-space:nowrap; }
.tl-state { font-size:.82rem; color:var(--muted); }
.tl-state b { color:var(--ink); }
.tl-waits { color:var(--urgent); }
.tl-track { position:relative; height:1.5rem; background:linear-gradient(var(--idle),var(--idle)) 0 50%/100% 1px no-repeat,
  repeating-linear-gradient(90deg,var(--line) 0 1px,transparent 1px calc(100% / var(--days))); }
.tl-track::after { content:""; position:absolute; top:-.15rem; bottom:-.15rem; left:var(--now); width:2px; background:var(--warn); z-index:3; }
.tl-seg { position:absolute; top:.2rem; height:1.1rem; border-radius:3px; font-size:.68rem; line-height:1.1rem; padding:0 .3rem; overflow:hidden;
  white-space:nowrap; color:var(--tl-ink); background:var(--tl-bg); z-index:1; }
.tl-plan { --tl-bg:var(--tl-c0); } .tl-build { --tl-bg:var(--tl-c1); } .tl-look { --tl-bg:var(--tl-c2); } .tl-review { --tl-bg:var(--tl-c3); }
.tl-gate { --tl-bg:var(--tl-c4); } .tl-bake { --tl-bg:var(--tl-c5); } .tl-check { --tl-bg:var(--tl-c6); }
.tl-day { opacity:.6; border:1px dashed var(--ink); }
.tl-quiet { opacity:.38; }
.tl-stub { border-right:3px double var(--ink); }
.tl-wait { position:absolute; top:.9rem; height:.5rem; border:1px solid var(--urgent); border-radius:2px; z-index:2; background:repeating-linear-gradient(45deg,var(--urgent) 0 3px,transparent 3px 6px); }
.tl-key .tl-wait { position:static; display:inline-block; width:1.1rem; height:.7rem; }
.tl-gap { display:inline-block; min-width:1.1rem; text-align:center; border:1px dashed var(--muted); border-radius:50%; color:var(--muted); cursor:help; }
.tl-ticks { position:relative; height:1.1rem; color:var(--muted); }
.tl-ticks small { position:absolute; transform:translateX(2px); white-space:nowrap; }
.tl-today { color:var(--warn); font-weight:700; }
.tl-axis { border-bottom:0; }
.tl-fold summary { cursor:pointer; padding:.4rem 0; color:var(--action); }
:root { --tl-ink:#fff; --tl-c0:#5d6c82; --tl-c1:#1f5fb8; --tl-c2:#0b7a82; --tl-c3:#7048a8; --tl-c4:#955607; --tl-c5:#17795e; --tl-c6:#55741a; }
@media (prefers-color-scheme: dark) { :root { --tl-ink:#101923; --tl-c0:#a3b0c1; --tl-c1:#7db3ff; --tl-c2:#5cc4cf; --tl-c3:#c0a3ff; --tl-c4:#f0b36a; --tl-c5:#6fd1a2; --tl-c6:#c9dd7a; } }
@media(max-width:950px) { .tl-row { grid-template-columns:1fr; gap:.2rem; padding:.5rem 0; } }
@media(max-width:950px) {
  .topic-group { display:block; }
  .topic-row { grid-template-columns:minmax(0,1fr) auto; gap:.4rem; padding:.8rem 0; }
  .topic-row > :first-child { grid-column:1/-1; }
  .topic-row > :last-child { grid-column:2; grid-row:2; }
}
.topic-card { border: 1px solid var(--line); border-radius: 8px; padding: .8rem; min-width: 0; overflow-wrap: anywhere; }
.topic-card .section-head { margin-bottom: .2rem; }
.topic-card details { border-top: 1px solid var(--line); margin-top: .5rem; padding-top: .4rem; }
.report-field { margin-top: .4rem; }
.report-field b { display: inline-block; margin-right: .25rem; }
.topic-counts { color: var(--muted); font-variant-numeric: tabular-nums; margin-top: .65rem; }
.ticket-brief { padding-block: .3rem; }
.state { display: inline-block; padding: .1rem .5rem; border-radius: 999px; background: var(--wash); color: var(--muted); font-size: .8rem; white-space: nowrap; }
.state-working { background: var(--action-bg); color: var(--action); }
.state-blocked { background: var(--urgent-bg); color: var(--urgent); }
.state-done, .state-closed { color: var(--done); }
.service-line { color: var(--muted); }
.work-grid { align-items: start; }
.work-grid .work-item { gap: .15rem .4rem; font-size: .85rem; }
.work-grid .work-title { flex: 1 1 100%; order: 1; font-weight: 500; }
.work-grid .work-item > :not(.chip, .prio, b) { order: 2; }
.work-control, .work-line { display:flex; flex-wrap:wrap; gap:.4rem; align-items:center; overflow-wrap:anywhere; }
.work-control { position:relative; font-size:.86rem; margin:.4rem 0; }
.work-control button { min-height:42px; padding:.45rem .8rem; color:var(--action); border-color:var(--action); background:var(--action-bg); }
.work-control button[data-withdraw="1"] { color:var(--muted); background:var(--surface); border-color:var(--line); }
.work-line { justify-content:space-between; border-top:1px solid var(--line); }
.work-line .work-control { max-width:100%; }
.work-group { border-top:1px solid var(--line); padding:.35rem 0; }
.work-group h3 { color:var(--muted); font-size:.85rem; margin:.25rem 0; }
.work-item { display:flex; flex-wrap:wrap; align-items:center; gap:.4rem; padding:.28rem 0; border-bottom:1px solid var(--line); overflow-wrap:anywhere; }
.work-title { font-weight:600; }
.session-line { margin-top:.4rem; }
.alert-actions { display: flex; flex-wrap: wrap; align-items: center; gap: .5rem; }
.alert-actions button, .alert-actions select { min-height: 44px; }
.alert-actions select { max-width: 100%; min-width: 0; padding: .5rem; font: inherit; background: var(--wash); color: var(--ink); }
.issue { border-left: 3px solid var(--urgent); padding: .35rem .7rem; margin-top: .4rem; }
a { color: var(--action); }
a:focus-visible, summary:focus-visible, button:focus-visible { outline: 2px solid var(--action); outline-offset: 3px; }
header { background: var(--surface); border-bottom: 1px solid var(--line); position: sticky; top: 0; z-index: 5; }
.shell { width: min(100% - 2rem, 110rem); margin-inline: auto; }
.heading { display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: .6rem 1rem; padding: 1rem 0 .65rem; }
h1, h2, h3, p { margin: 0; }
h1 { font-size: 1.55rem; line-height: 1.2; letter-spacing: -.035em; }
h2 { font-size: 1.1rem; letter-spacing: -.015em; }
h3 { font-size: .92rem; }
.tabs { display: flex; gap: .25rem; overflow-x: auto; scrollbar-width: thin; }
.tabs a { flex: none; padding: .45rem .8rem; font-weight: 600; text-decoration: none; color: var(--muted);
  border-bottom: 3px solid transparent; white-space: nowrap; }
.tabs a:hover { color: var(--ink); }
.tabs button { flex: none; padding: .45rem .8rem; font-weight: 600; color: var(--muted);
  border: 0; border-bottom: 3px solid transparent; border-radius: 0; background: none; white-space: nowrap; }
.tabs button:hover { color: var(--ink); }
.tabs a[aria-selected="true"] { color: var(--action); border-bottom-color: var(--action); }
.count { display: inline-block; min-width: 1.3rem; padding: 0 .35rem; border-radius: 999px; background: var(--urgent-bg);
  color: var(--urgent); font-size: .75rem; text-align: center; }
.tab-panel > * + * { margin-top: .8rem; }
.refresh { display: flex; flex-wrap: wrap; align-items: center; gap: .5rem .85rem; }
button.quiet { font-weight: 500; padding: .1rem .45rem; font-size: .8rem; }
input, textarea { font: inherit; color: var(--ink); background: var(--surface); border: 1px solid var(--line); border-radius: 6px;
  padding: .3rem .45rem; width: 100%; }
input[type=checkbox] { width: auto; margin-right: .4rem; }
button { font: inherit; font-weight: 600; color: var(--action); background: var(--action-bg); border: 1px solid var(--line);
  padding: .3rem .6rem; border-radius: 6px; cursor: pointer; }
main { padding-block: .9rem 2rem; }
main > * + * { margin-top: .8rem; }
section { scroll-margin-top: 8rem; }
section { min-width: 0; padding: .85rem 1rem; background: var(--surface); border: 1px solid var(--line); border-radius: 10px; }
.section-head { display: flex; justify-content: space-between; flex-wrap: wrap; align-items: baseline; gap: .25rem 1rem;
  margin-bottom: .65rem; }
.dim, time { color: var(--muted); }
time, .number { font-variant-numeric: tabular-nums; white-space: nowrap; }
.note, .alert { color: var(--warn); }
.alert { font-weight: 600; }
.waits { border-top: 3px solid var(--urgent); }
.waits h3 { margin: .7rem 0 .3rem; }
.waits > details { border-top: 1px solid var(--line); padding-block: .35rem; }
.waits .info { margin-bottom: .3rem; }
.send-dialog { width: min(42rem, calc(100% - 2rem)); padding: 0; border: 1px solid var(--line); border-radius: 12px;
  background: var(--surface); color: var(--ink); box-shadow: 0 18px 50px rgba(0,0,0,.25); }
.send-dialog::backdrop { background: rgba(10,20,35,.45); }
.send { display: grid; gap: .6rem; padding: 1rem 1.1rem; }
.send .dialog-head { display: flex; justify-content: space-between; align-items: center; }
.send label { display: grid; gap: .15rem; font-size: .82rem; font-weight: 600; color: var(--muted); }
.queue-table ul.tickets {margin:.25rem 0;padding-left:1.1rem}
.queue-table td:first-child {white-space:nowrap;vertical-align:top}
#queue-slots p {margin:.45rem 0;overflow-wrap:anywhere}
.comms-tools { display: flex; flex-wrap: wrap; gap: .5rem; align-items: center; }
.comms-tools .compose { padding: .4rem .9rem; color: #fff; background: var(--action); border-color: var(--action); }
@media (prefers-color-scheme: dark) { .comms-tools .compose { color: var(--plane); } }
.send .request-toggle { display: flex; align-items: center; gap: .5rem; min-height: 2.5rem; font-weight: 400; cursor: pointer; }
.send .request-toggle input { flex: none; width: 1rem; height: 1rem; margin: 0; cursor: pointer; }
.send .two { display: grid; grid-template-columns: 1fr 1fr; gap: .5rem; }
.send .row { display: flex; align-items: center; gap: .6rem; flex-wrap: wrap; }
.send .replying { color: var(--urgent); font-weight: 600; }
.send p { font-size: .8rem; }
.entry.unread { border-color: var(--action); box-shadow: inset 3px 0 0 var(--action); }
.new { color: var(--surface); background: var(--action); border-radius: 4px; padding: 0 .3rem; font-weight: 700; font-size: .7rem; }
.long[open] > summary { display: none; }
.long > summary { list-style: none; }
.long > summary::after { content: " more"; color: var(--action); font-weight: 600; }
.tiles + .table-wrap { margin-top: .65rem; }
.tiles { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 6.5rem), 1fr)); gap: .5rem; }
.tile { padding: .5rem .65rem; background: var(--wash); border: 1px solid var(--line); border-radius: 7px; }
a.tile { text-decoration: none; color: inherit; display: block; }
a.tile:hover { border-color: var(--action); }
.tile b { display: block; font-size: 1.35rem; line-height: 1.1; }
.tile span { color: var(--muted); font-size: .8rem; }
.table-wrap { overflow-x: auto; }
table { width: 100%; border-collapse: collapse; font-size: .85rem; }
th, td { padding: .35rem .55rem; vertical-align: top; border-bottom: 1px solid var(--line); text-align: left; }
thead { background: var(--wash); }
thead th { color: var(--muted); font-weight: 650; }
tbody th { font-weight: 600; }
tbody tr:last-child > * { border-bottom: 0; }
.number { text-align: right; }
.bar { display: flex; gap: 2px; height: .7rem; }
.bar i { display: block; border-radius: 3px; min-width: 2px; }
.phase-bar { display: flex; align-items: center; gap: .5rem; min-width: 7rem; }
.legend { display: flex; flex-wrap: wrap; gap: .2rem .85rem; margin-top: .65rem; font-size: .8rem; color: var(--muted); }
.legend i, .chip i { display: inline-block; width: .55rem; height: .55rem; border-radius: 50%; margin-right: .25rem; }
details > summary { cursor: pointer; }
summary { overflow-wrap: anywhere; }
.info { margin: .25rem 0 .5rem .9rem; font-size: .82rem; color: var(--muted); overflow-wrap: anywhere; }
.info b { color: var(--ink); }
.feed { display: grid; gap: .55rem; }
.entry { min-width: 0; padding: .65rem .85rem; border: 1px solid var(--line); border-left: 3px solid var(--line); border-radius: 8px; background: var(--surface); }
.entry.kind-question { border-left-color: var(--urgent); background: var(--urgent-bg); }
.entry.kind-answer { border-left-color: var(--done); background: var(--wash); }
.entry.kind-message { border-left-color: var(--s2); }
.entry.kind-note, .entry.kind-topic { border-left-color: var(--s4); }
.entry-meta { display: flex; flex-wrap: wrap; gap: .2rem .7rem; align-items: center; color: var(--muted); font-size: .8rem; }
.entry-meta b { color: var(--ink); padding: 0 .4rem; border-radius: 999px; background: var(--wash); font-weight: 650; }
.entry-meta time { margin-left: auto; }
.entry-text { margin-top: .35rem; white-space: pre-wrap; overflow-wrap: anywhere; max-width: 110ch; line-height: 1.55; }
.responses { margin: .45rem 0 0 .25rem; padding-left: .55rem; border-left: 1px solid var(--line); }
.responses > .entry + .entry { margin-top: .35rem; }
.inline { margin-top: .4rem; }
.inline .row { display: flex; flex-wrap: wrap; gap: .3rem; align-items: center; margin-top: .2rem; }
.inline input { flex: 1 1 12rem; min-width: 0; }
.options { margin: .3rem 0 0; padding-left: 1.5rem; overflow-wrap: anywhere; }
.options b { color: var(--urgent); font-size: .78rem; }
.lane { display: grid; grid-template-columns: minmax(0, 3fr) minmax(3rem, 2fr); gap: .5rem; align-items: center;
  padding: .15rem 0; font-size: .83rem; }
.lane .time { position: relative; height: .7rem; background: linear-gradient(var(--line), var(--line)) 0 50% / 100% 1px no-repeat; }
.lane .time i { position: absolute; top: 0; height: 100%; border-radius: 3px; min-width: 3px; }
.track { border-top: 1px solid var(--line); padding: .3rem 0; }
.track > div { margin: .3rem 0 .3rem .85rem; }
.track .bar { display: inline-flex; width: 5rem; vertical-align: middle; }
.queue-group + .queue-group { margin-top: .65rem; }
.queues { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 28rem), 1fr)); gap: .8rem; align-items: start; margin: .6rem 0; }
.queue { border: 1px solid var(--line); border-radius: 10px; padding: .6rem .8rem; min-width: 0; }
.queue > h3 { margin: 0 0 .4rem; }
.queue h4 { margin: .2rem 0 .3rem; }
.queue-group h3 { margin-bottom: .25rem; }
.queue-table th:first-child, .queue-table td:first-child { white-space: nowrap; }
.queue-table td:last-child { overflow-wrap: anywhere; }
.queue-table tr { border-left: 3px solid var(--idle); }
.queue-table .bake { border-color: var(--s0); }
.queue-table .landing { border-color: var(--s1); }
.landing-kind { font-size: .85em; padding: 0 .35rem; border-radius: 4px; background: var(--idle); }
.landing-kind.needs-bake, .landing-kind.full-bake { background: var(--s0); color: #fff; }
.queue-table .screenshots { border-color: var(--s2); }
.queue-table .tests { border-color: var(--s3); }
.machine-board { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 24rem), 1fr)); gap: .8rem; align-items: start; }
.machine-board .machine { padding: .8rem .9rem; background: var(--surface); }
.machine-board h4 { margin: .7rem 0 .25rem; font-size: .82rem; color: var(--muted); text-transform: uppercase; letter-spacing: .04em; }
.landed-marks { display: flex; flex-wrap: wrap; gap: .25rem; }
.landed-marks span { font-size: .75rem; padding: 0 .35rem; border-radius: 4px; background: var(--wash); border: 1px solid var(--line); white-space: nowrap; }
.landed-marks .failed { color: var(--warn); }
.machines, .cards { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 16rem), 1fr)); gap: .5rem; align-items: start; }
.machine, .card { min-width: 0; border: 1px solid var(--line); border-radius: 7px; padding: .5rem .7rem; overflow-wrap: anywhere; }
.machine h3 { text-transform: capitalize; }
.meter { display: grid; grid-template-columns: 2.4rem minmax(2rem, 1fr) minmax(7rem, auto); gap: .5rem; align-items: center;
  font-size: .8rem; margin: .22rem 0; }
.meter .track2 { height: .45rem; background: var(--wash); border: 1px solid var(--line); border-radius: 4px; overflow: hidden; }
.meter .track2 i { display: block; height: 100%; background: var(--s1); }
.meter.warn .track2 i { background: var(--s0); }
.meter.crit .track2 i { background: var(--warn); }
.run-free { opacity: .6; }
.job-kind { display: inline-block; font-size: .7rem; font-weight: 700; text-transform: uppercase; letter-spacing: .04em; border-radius: 4px;
  padding: 0 .35rem; margin-right: .35rem; color: #fff; background: var(--muted); }
.job-kind.landing { background: var(--s1); } .job-kind.bake, .job-kind.trial-bake, .job-kind.preview { background: var(--s0); }
.job-kind.screenshots { background: var(--s2); } .job-kind.test { background: var(--s3); } .job-kind.gate { background: var(--s4); }
.busy-line { font-size: .82rem; border-top: 1px solid var(--line); padding: .16rem 0; overflow-wrap: anywhere; }
.dot { display: inline-block; width: .55rem; height: .55rem; border-radius: 50%; margin-right: .25rem; background: var(--idle); }
.dot.busy { background: var(--done); }
.tag { font-size: .7rem; font-weight: 700; text-transform: uppercase; letter-spacing: .04em; color: var(--muted);
  background: var(--wash); border: 1px solid var(--line); border-radius: 4px; padding: 0 .25rem; }
.chip { font: .78rem ui-monospace, monospace; background: var(--wash); border: 1px solid var(--line); border-radius: 4px;
  padding: .06rem .3rem; white-space: nowrap; }
.days { display: flex; align-items: flex-end; gap: 2px; height: 5rem; border-bottom: 1px solid var(--line); }
.days div { flex: 1; display: flex; flex-direction: column; justify-content: flex-end; align-items: center; height: 100%;
  font-size: .75rem; color: var(--muted); }
.days i { display: block; width: 70%; max-width: 1.8rem; background: var(--s1); border-radius: 4px 4px 0 0; }
.dates { display: flex; gap: 2px; font-size: .7rem; color: var(--muted); margin-bottom: .7rem; }
.dates span { flex: 1; text-align: center; }
@media (max-width: 34rem) { .shell { width: calc(100% - 1rem); } section { padding-inline: .65rem; } .lane { grid-template-columns: 1fr; }
  .queues, .machine-board { grid-template-columns: minmax(0, 1fr); }
  .queue-table td, .queue-table tr { display: block; } .queue-table td { border-bottom: 0; }
  .entry-meta time { margin-left: 0; } header { position: static; } .send .two { grid-template-columns: 1fr; }
  body:has(.topic-focus:not([hidden])) .tabs { flex-wrap:nowrap; }
  body:has(.topic-focus:not([hidden])) .heading > :first-child { display:none; }
  body:has(.topic-focus:not([hidden])) .heading { padding:.3rem; }
  .topic-metrics { grid-template-columns:repeat(3,1fr); font-size:.78rem; }
  .topic-metrics > * { padding:.35rem; }
  .topic-metrics strong { font-size:1.1rem; }
  .topic-row .prio { max-width:10rem; }
  .topic-row .prio button { min-height:2.5rem; min-width:2.3rem; }
  h1 { font-size: 1.25rem; } .heading { padding-top: .6rem; } .tabs { flex-wrap: wrap; } .tabs a { padding: .35rem .5rem; } }
"""
SCRIPT = """
const token = () => document.querySelector('meta[name="page-token"]').content;
const KEPT = "indemma-status-view";
const kept = (() => { try { return JSON.parse(sessionStorage.getItem(KEPT)) || {}; } catch { return {}; } })();
const opened = kept.opened || {};
const keep = () => { try { sessionStorage.setItem(KEPT, JSON.stringify({ opened, y: window.scrollY, hash: location.hash })); } catch {} };
const choose = (scroll = true) => {
  const panels = [...document.querySelectorAll(".tab-panel")];
  const want = decodeURIComponent(location.hash.slice(1));
  const target = want ? document.getElementById(want) || document.getElementById("panel-" + want) : null;
  const focus = target && target.closest(".topic-focus");
  const topics = document.getElementById("panel-topics");
  for (const child of topics.children) child.hidden = focus ? child !== focus : child.classList.contains("topic-focus");
  const panel = (target && target.closest(".tab-panel")) || panels[0];
  panels.forEach((p) => { p.hidden = p !== panel; });
  document.querySelectorAll("[data-tab]").forEach((a) => a.setAttribute("aria-selected", String("panel-" + a.dataset.tab === panel.id)));
  if (!scroll) return;
  if (focus === target && focus) {
    focus.querySelector("h2").focus({preventScroll:true});
    window.scrollTo(0,0);
    return;
  }
  if (target && target !== panel) target.scrollIntoView(); else window.scrollTo(0, 0);
};
const reopen = (root) => root.querySelectorAll("details[id]").forEach((d) => { if (d.id in opened) d.open = opened[d.id]; });
document.addEventListener("toggle", (ev) => { if (ev.target.id && ev.isTrusted) { opened[ev.target.id] = ev.target.open; keep(); } }, true);
window.addEventListener("hashchange", () => { choose(); keep(); });
window.addEventListener("pagehide", keep);
reopen(document);
if (kept.hash === location.hash && kept.y) { choose(false); window.scrollTo(0, kept.y); } else choose();
const FIELDS = "a, button, summary, input:not([type=hidden]), textarea";
const spotOf = (el) => { const home = el && el.closest && el.closest("[id]");
  return home ? [home.id, [...home.querySelectorAll(FIELDS)].indexOf(el)] : null; };
const fieldAt = (spot) => { const home = spot && document.getElementById(spot[0]); return home ? home.querySelectorAll(FIELDS)[spot[1]] : null; };
const parts = (root) => new Map([...root.querySelectorAll("main section[id], [data-part]")].map((el) => [el.id, el]));
const checked = (field) => ["checkbox", "radio"].includes(field.type);
const edited = (field) => !field.closest("#comms-older") && (checked(field) ? field.checked : Boolean(field.value));
const served = new Map([...parts(document)].map(([id, el]) => [id, el.outerHTML]));
const swap = (fresh) => {
  const meta = 'meta[name="page-token"]';
  const nextToken = fresh.querySelector(meta)?.content;
  if (nextToken) document.querySelector(meta).content = nextToken;
  const y = window.scrollY, focus = spotOf(document.activeElement);
  const typed = [...document.querySelectorAll("main input:not([type=hidden]), main textarea")].filter(edited)
    .map((f) => [spotOf(f), checked(f) ? f.checked : f.value]);
  const now = parts(document), next = parts(fresh);
  if (now.size !== next.size || [...next.keys()].some((id) => !now.has(id))) {
    document.querySelector("header").replaceWith(document.adoptNode(fresh.querySelector("header")));
    document.querySelector("main").replaceWith(document.adoptNode(fresh.querySelector("main")));
    served.clear();
    parts(document).forEach((el, id) => served.set(id, el.outerHTML));
  } else {
    next.forEach((el, id) => { const html = el.outerHTML; if (served.get(id) === html) return;
      served.set(id, html); now.get(id).replaceWith(document.adoptNode(el)); });
  }
  reopen(document); choose(false);
  typed.forEach(([spot, value]) => { const field = fieldAt(spot); if (!field) return;
    if (checked(field)) field.checked = value; else if (!field.value) field.value = value; });
  const back = fieldAt(focus); if (back) back.focus({ preventScroll: true });
  window.scrollTo(0, y);
};
let fetching = false, last = Date.now();
const again = async () => {
  if (fetching) return;
  fetching = true; last = Date.now();
  try {
    const reply = await fetch(document.body.dataset.refresh ? "/" : "/?pause", { cache: "no-store" });
    if (reply.ok) { swap(new DOMParser().parseFromString(await reply.text(), "text/html")); restoreOlder(); }
  } catch (error) { console.warn(error); } finally { fetching = false; }
};
const busy = () => document.querySelector("dialog[open]") || (window.typing && window.typing()) || document.activeElement?.matches("input, textarea, select")
  || [...document.querySelectorAll(".alert-actions select")].some(field => field.value)
  || [...document.querySelectorAll("main input:not([type=hidden]), main textarea")].some(edited)
  || String(window.getSelection() || "").length > 0;
const every = Number(document.body.dataset.refresh || 0);
if (every) setInterval(() => { if (Date.now() - last >= every * 1000 && !busy()) again(); }, 1000);
const draftKey = (field) => { const ask = field.closest(".ask"), q = field.closest(".q"), form = field.closest("form[data-parent]");
  return ask ? "ask " + ask.dataset.ticket + " " + (q ? q.dataset.qid : "") : form ? "form " + form.dataset.parent : ""; };
const drafts = (root) => new Map([...root.querySelectorAll("input:not([type=hidden]), textarea")]
  .filter((field) => edited(field) && draftKey(field)).map((field) => [draftKey(field), field.value]));
const forYou = async () => {
  try {
    const reply = await fetch("/foryou", { cache: "no-store" });
    if (!reply.ok) { again(); return; }
    const data = await reply.json();
    const panel = document.getElementById("panel-acceptance"), y = window.scrollY, kept = drafts(panel);
    panel.innerHTML = data.html; reopen(panel);
    panel.querySelectorAll("input:not([type=hidden]), textarea").forEach((field) => {
      if (kept.has(draftKey(field))) field.value = kept.get(draftKey(field)); });
    parts(panel).forEach((el, id) => served.set(id, el.outerHTML));
    const tab = document.querySelector('[data-tab="acceptance"]');
    tab.querySelector(".count")?.remove();
    if (data.count) tab.insertAdjacentHTML("beforeend", ' <span class="count">' + data.count + '</span>');
    window.scrollTo(0, y);
  } catch { again(); }
};
const refreshAfter = (element) => element && element.isConnected && element.closest("#panel-acceptance") ? forYou() : again();
const post = (body) => boardFetch("/say", { method: "POST", headers: { "Content-Type": "application/json" },
  body: JSON.stringify({ token: token(), ...body }) });
const older = { q: "", show: 30, call: 0, timer: 0, open: () => document.getElementById("older-messages")?.open };
const loadOlder = async () => {
  if (!older.open()) return;
  const call = ++older.call, said = (text) => { document.querySelector("[data-older-said]").textContent = text; };
  try {
    const reply = await fetch("/messages?" + new URLSearchParams({ q: older.q, show: older.show }), { cache: "no-store" });
    const text = await reply.text();
    if (call !== older.call) return;
    if (!reply.ok) { said("Could not load messages. Refresh to try again."); return; }
    const place = document.querySelector("[data-older]");
    said("");
    if (older.text !== text || !place.childElementCount) { older.text = text; place.innerHTML = text; reopen(place); }
  } catch { if (call === older.call) said("Connection lost. Refresh to try again."); }
};
const restoreOlder = () => {
  const field = document.querySelector("[data-older-search]");
  if (field && field.value !== older.q) field.value = older.q;
  loadOlder();
};
document.addEventListener("input", (event) => {
  if (!event.target.matches("[data-older-search]")) return;
  older.q = event.target.value; older.show = 30;
  clearTimeout(older.timer); older.timer = setTimeout(loadOlder, 300);
});
document.addEventListener("toggle", (event) => { if (event.target.id === "older-messages") loadOlder(); }, true);
document.addEventListener("click", (event) => {
  const more = event.target.closest("[data-more]");
  if (more) { older.show = Number(more.dataset.more); loadOlder(); }
});
document.addEventListener("click", async (event) => {
  const work = event.target.closest("[data-work]");
  if (work) {
    const note = work.parentElement.querySelector("[role=status]");
    const data = work.dataset;
    work.disabled = true;
    note.textContent = "Saving…";
    try {
      const result = await boardFetch("/work", {method:"POST", headers:{"Content-Type":"application/json"},
        body:JSON.stringify({token:token(), action:data.work, topic:data.topic, ticket:data.item,
          revision:data.revision, withdraw:data.withdraw === "1"})});
      note.textContent = await result.text();
      if (result.ok) await refreshAfter(work);
    } catch { note.textContent = "Refresh to check whether the request was saved."; }
    finally { work.disabled = false; }
    return;
  }
  const control = event.target.closest("[data-alert-action]");
  if (control) {
    const group = control.closest("[data-alert]");
    const note = group.querySelector("[role=status]");
    const picker = group.querySelector("select");
    const action = control.dataset.alertAction;
    if (action === "clarify" && !picker?.value) {
      note.textContent = "Choose a session first.";
      picker?.focus();
      return;
    }
    control.disabled = true;
    try {
      const response = await boardFetch("/alert", { method: "POST", headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ token: token(), key: group.dataset.alert, action, to: picker?.value }) });
      note.textContent = await response.text();
      if (response.ok) {
        if (picker) picker.value = "";
        await refreshAfter(group);
      }
    } catch { note.textContent = "Connection lost. Refresh to check the result."; }
    finally { control.disabled = false; }
    return;
  }
  const layout = event.target.closest("[data-layout-editor]");
  if (layout) {
    const note = layout.parentElement.querySelector("[data-layout-status]");
    const tab = window.open("about:blank", "_blank");
    layout.disabled = true;
    note.textContent = "Starting…";
    try {
      const reply = await boardFetch("/layout-editor", {method:"POST", headers:{"Content-Type":"application/json"},
        body:JSON.stringify({token:token()})});
      const said = await reply.text();
      if (reply.ok) { note.textContent = ""; if (tab) tab.location = said; else window.location = said; }
      else { if (tab) tab.close(); note.textContent = said; }
    } catch { if (tab) tab.close(); note.textContent = "Connection lost. Check the board."; }
    finally { layout.disabled = false; }
    return;
  }
  const button = event.target.closest("[data-resolve]");
  if (!button) return;
  button.disabled = true;
  const response = await post({ action: "resolve", id: button.dataset.resolve });
  if (response.ok) await refreshAfter(button); else { button.disabled = false; button.textContent = await response.text(); }
});
const sendForm = () => document.getElementById("send");
const plain = (form) => { form.parent.value = ""; form.kind.value = ""; form.to.disabled = false; form.querySelector(".replying").hidden = true; };
const answer = async (form, text, button) => {
  button.disabled = true;
  const sent = await post({ parent: form.dataset.parent, kind: form.dataset.kind, text }).finally(() => { button.disabled = false; });
  const said = form.querySelector(".said");
  said.textContent = await sent.text();
  if (sent.ok) setTimeout(() => refreshAfter(form), 600);
};
document.addEventListener("submit", async (ev) => {
  const form = ev.target;
  if (form.matches("[data-keep-tab]")) { form.action = "/" + location.hash; keep(); return; }
  if (form.matches("form.inline")) {
    ev.preventDefault();
    if (!form.text.value.trim()) return;
    answer(form, form.text.value, form.querySelector("[type=submit]"));
    return;
  }
  if (!form.matches("#send")) return;
  ev.preventDefault();
  const button = form.querySelector("[type=submit]");
  button.disabled = true;
  const sent = await post(Object.fromEntries(new FormData(form))).finally(() => { button.disabled = false; });
  form.querySelector(".said").textContent = await sent.text();
  if (!sent.ok) return;
  form.reset(); plain(form);
  setTimeout(() => { form.closest("dialog")?.close(); form.querySelector(".said").textContent = ""; again(); }, 700);
});
document.addEventListener("click", async (ev) => {
  const link = ev.target.closest("a[data-keep-tab]");
  if (link) { link.href = link.href.split("#")[0] + location.hash; keep(); return; }
  const pick = ev.target.closest("[data-pick]");
  if (pick) { answer(pick.closest("form.inline"), pick.dataset.pick, pick); return; }
  const form = sendForm();
  const respond = ev.target.closest("[data-respond]");
  const opening = () => { const box = form.closest("dialog"); if (box && !box.open) box.showModal(); };
  if (ev.target.closest("[data-compose]") && form) { plain(form); opening(); form.to.focus(); return; }
  if (respond && form) {
    opening();
    form.parent.value = respond.dataset.parent; form.kind.value = respond.dataset.respond; form.to.disabled = true;
    const line = form.querySelector(".replying");
    line.querySelector("span").textContent = "Replying to "
      + respond.dataset.who + " (" + respond.dataset.parent + ")";
    line.hidden = false; form.text.focus(); return;
  }
  if (ev.target.closest("[data-cancel]") && form) { plain(form); return; }
  if (ev.target.closest("[data-close]") && form) { form.closest("dialog")?.close(); return; }
  const ack = ev.target.closest("[data-ack]");
  if (ack) { const sent = await post({ action: "ack", ids: ack.dataset.ack.split(" ") }); if (sent.ok) again(); else ack.textContent = await sent.text(); }
});
"""


def e(text) -> str:
    return html.escape(str(text))


def linked(text) -> str:
    return status_board.TICKET.sub(lambda m: f'<a href="/ticket/{m[0]}" target="_blank" rel="noopener">{m[0]}</a>', e(text))


def key(kind: str, *parts) -> str:
    return f"{kind}-" + hashlib.sha1("\x1f".join(map(str, parts)).encode()).hexdigest()[:12]


def elapsed(at: datetime.datetime, now: datetime.datetime) -> str:
    return (f'<time datetime="{at.isoformat()}" title="{at.astimezone().strftime("%Y-%m-%d %H:%M %Z")}">'
            f'{status_board.relative(at, now)}</time>')


def fill(column: str) -> str:
    if column == "assigned":
        return "var(--assigned)"
    for at, (phase, stages) in enumerate(PHASES.items()):
        if column == phase or column in stages:
            return f"var(--s{at})"
    return "var(--done)" if column == "closed" else "var(--idle)"


def tiles(counted: dict, landings: list[dict], now: datetime.datetime) -> str:
    total = {c: sum(row[c] for row in counted.values()) for c in status_board.COLUMNS}
    week = now.timestamp() - 7 * 86400
    landed = sum(len(p["branches"]) for p in landings if p["at"] >= week)
    said = [(total["in-progress"], "in progress", "#tickets-in-progress"),
            (total["assigned"], "assigned", "#assigned-tickets"),
            (total["handed-over"], "handed over", "#tickets-handed-over"),
            (total["package"] + total["baking"], "in a landing", "#tickets-in-landing"),
            (total["shots"] + total["live"], "landed, to verify", ""),
            (total["user"], "for your look", ""),
            (landed, "named branches landed, 7 days", "")]
    out = []
    for n, label, href in said:
        inner = f"<b>{n}</b><span>{e(label)}</span>"
        out.append(f'<a class="tile" href="{href}">{inner}</a>' if href else f'<div class="tile">{inner}</div>')
    return '<div class="tiles">' + "".join(out) + "</div>"


def active_stage_item(ticket: dict, live: bool = False) -> str:
    assign = ticket.get("assignment") or {}
    who = short(status_store.clean_name(ticket.get("owner") or assign.get("name") or assign.get("session") or "unassigned"))
    track = ticket.get("assigned_track") or ""
    place = {"worktree": ticket.get("worktree") or assign.get("worktree"), "branch": ticket.get("branch"),
             "note": " ".join(str(ticket.get("stage_note", "")).split())}
    hover = "\n".join(f"{name}: {value}" for name, value in place.items() if value)
    return (f'<div class="busy-line" title="{e(hover)}"><span class="chip"><i style="background:{fill(ticket["column"])}"></i>{linked(ticket["id"])}</span> '
            f'{status_priority.control(ticket, live)} {e(status_board.brief(status_board.ticket_title(ticket), 110))} '
            f'<span class="dim">· {e(who)}{f" · {e(track)}" if track else ""}</span> {status_accept.goto(ticket.get("rooms", []))}'
            f'{status_accept.thumbs(ticket["id"], ticket.get("pictures", []), small=True)}</div>')


def active_stage_list(board: dict, live: bool) -> str:
    groups = [("tickets-in-progress", "In progress", ("in-progress",), True),
              ("tickets-handed-over", "Handed over", ("handed-over",), True),
              ("tickets-in-landing", "In a landing", ("package", "baking"), False)]
    out = []
    for anchor, label, stages, always_open in groups:
        rows = status_board.in_stage(board["records"], stages, board.get("track_map"))
        if not rows and not always_open:
            continue
        open_attr = " open" if stages == ("handed-over",) and rows else ""
        body = "".join(active_stage_item(r, live) for r in rows) or '<p class="dim">None</p>'
        out.append(f'<details id="{anchor}"{open_attr}><summary>{e(label)} ({len(rows)})</summary>{body}</details>')
    return '<div class="not-started">' + "".join(out) + "</div>" if out else ""


NOT_STARTED_SHOWN = 40


def not_started_list(board: dict, live: bool) -> str:
    found = status_board.not_started(board["records"], board.get("track_map"))
    out = []
    for kind, rows in found.items():
        if not rows:
            continue
        spread = ", ".join(f"{p} {n}" for p in ("P0", "P1", "P2", "P3") if (n := sum(1 for r in rows if r.get("priority") == p)))
        more = f'<div class="dim">+{len(rows) - NOT_STARTED_SHOWN} more: tools/task_index.py list --kind={e(kind)} --status=open</div>' if len(rows) > NOT_STARTED_SHOWN else ""
        out.append(f'<details id="{key("not-started", kind)}"><summary>{e(status_board.KINDS[kind])}: {len(rows)} open ({e(spread)})</summary>'
                   f'{"".join(backlog_item(r, live) for r in rows[:NOT_STARTED_SHOWN])}{more}</details>')
    return '<div class="not-started"><h3>Open tickets</h3>' + "".join(out) + "</div>" if out else ""


def assigned_list(board: dict, live: bool) -> str:
    found = status_board.assigned_by_track(board["records"], board.get("track_map"))
    if not found:
        return ""
    out = ['<div class="not-started"><h3 id="assigned-tickets">Assigned tickets</h3>']
    for track, rows in found.items():
        spread = ", ".join(f"{p} {n}" for p in ("P0", "P1", "P2", "P3") if (n := sum(1 for r in rows if r.get("priority") == p)))
        more = f'<div class="dim">+{len(rows) - NOT_STARTED_SHOWN} more</div>' if len(rows) > NOT_STARTED_SHOWN else ""
        out.append(f'<details id="{key("assigned", track)}"><summary>{e(track)}: {len(rows)} assigned ({e(spread)})</summary>'
                   f'{"".join(backlog_item(r, live, track) for r in rows[:NOT_STARTED_SHOWN])}{more}</details>')
    out.append("</div>")
    return "".join(out)


def ticket_split_row(kind: str, row: dict, open_count: int, assigned_count: int = 0, aside_count: int | None = None) -> str:
    landing = row["package"] + row["baking"]
    verify = row["shots"] + row["live"] + row["user"]
    aside_cell = f'<td class="number" title="parked, blocked or waiting on review or verification, no stage">{aside_count}</td>' if aside_count is not None else ""
    return (f'<tr><th scope="row">{e(status_board.KINDS[kind])}</th><td class="number">{open_count}</td>'
            f'<td class="number">{assigned_count}</td>'
            f'<td class="number">{row["in-progress"]}</td><td class="number">{row["handed-over"]}</td>'
            f'<td class="number">{landing}</td><td class="number">{verify}</td>{aside_cell}'
            f'<td class="number">{row["closed"]}</td></tr>')


OVERVIEW_KINDS = tuple(sorted((kind for kind in ticket_ids.KINDS if kind != "feature"), key=lambda kind: {"mapedit": 1, "bake": 2}.get(kind, 0)))


def tickets_widget(board: dict, kinds: tuple[str, ...] = (), ident: str = "tickets-summary", title: str = "Tickets") -> str:
    tracked = board.get("track_map")
    counted = status_board.counts(board["records"], tracked)
    starts = status_board.not_started(board["records"], tracked)
    out = [f'<section id="{ident}"><div class="section-head"><h2>{e(title)}</h2></div>'
           '<div class="table-wrap"><table aria-label="Ticket types"><thead><tr><th scope="col">Type</th>'
           '<th scope="col" class="number">Open</th><th scope="col" class="number">Assigned</th><th scope="col" class="number">In progress</th>'
           '<th scope="col" class="number">Handed over</th><th scope="col" class="number">Landing</th>'
           '<th scope="col" class="number">Verify</th><th scope="col" class="number">Closed</th></tr></thead><tbody>']
    for kind in kinds or counted:
        out.append(ticket_split_row(kind, counted[kind], len(starts[kind]), counted[kind]["assigned"]))
    out.append("</tbody></table></div></section>")
    return "".join(out)


def tickets(board: dict, now: datetime.datetime, live: bool = False) -> str:
    tracked = board.get("track_map")
    counted = status_board.counts(board["records"], tracked)
    out = ['<section id="tickets"><div class="section-head"><h2>Tickets by stage</h2></div>',
           '<p><a href="/efficiency">Agent efficiency · last 24 hours</a></p>' if live else "",
           tiles(counted, board.get("landings", []), now),
           '<div class="table-wrap"><table aria-label="Tickets by stage"><thead><tr><th scope="col">Type</th>'
           '<th scope="col" class="number">Open</th><th scope="col" class="number">Assigned</th><th scope="col" class="number">In progress</th>'
           '<th scope="col" class="number">Handed over</th><th scope="col" class="number">Landing</th>'
           '<th scope="col" class="number">Verify</th><th scope="col" class="number">Set aside</th>'
           '<th scope="col" class="number">Closed</th></tr></thead><tbody>']
    starts = status_board.not_started(board["records"], tracked)
    aside = status_board.set_aside(board["records"], tracked)
    for kind, row in counted.items():
        out.append(ticket_split_row(kind, row, len(starts[kind]), row["assigned"], aside[kind]))
    out.append('</tbody></table></div>')
    checks = verification_routes.waiting(board["records"])
    if checks:
        out.append(f'<details><summary>Verification · {len(checks)} routed tickets</summary><ul>')
        for row in checks:
            out.append(f'<li><b>{e(row["title"])}</b> · {e(row.get("stage_note") or status_board.stage_label(row["stage"]))}</li>')
        out.append('</ul></details>')
    out.append(active_stage_list(board, live) + assigned_list(board, live) + not_started_list(board, live) + "</section>")
    return "".join(out)


MEMORY_LOW_GB, SWAP_LOW_GB, DISK_LOW_GB, DISK_SHORT_GB = 4, 4, 15, 40
LANE_DAYS = 60


def meter(label: str, used: float | None, text: str, level: str = "") -> str:
    width = 0 if used is None else max(0, min(100, used))
    return (f'<div class="meter {level}"><span>{e(label)}</span><div class="track2"><i style="width:{width:.0f}%"></i></div>'
            f'<span class="{"alert" if level == "crit" else "dim"}">{e(text)}</span></div>')


def health(one: dict, now: datetime.datetime) -> str:
    free, total = one.get("memory_free_gb"), one.get("memory_total_gb")
    swap, swap_total = one.get("swap_free_gb"), one.get("swap_total_gb")
    disk, room = one.get("disk_free_gb"), one.get("disk_total_gb")
    load, cores = one.get("load"), one.get("cores")
    out = [meter("CPU", None if load is None or not cores else load / cores * 100,
                 "no data yet" if load is None else f"load {load} of {cores} cores"),
           meter("RAM", None if free is None or not total else (total - free) / total * 100,
                 "no data" if free is None else f"{free} GB free" + (f" of {total}" if total else ""),
                 "crit" if free is not None and free < MEMORY_LOW_GB else ""),
           meter("Swap", None if swap is None or not swap_total else (swap_total - swap) / swap_total * 100,
                 "no data" if swap is None else "none set up" if not swap_total else f"{swap} GB free of {swap_total}",
                 "warn" if swap is not None and swap_total and swap < SWAP_LOW_GB else ""),
           meter("Disk", None if disk is None or not room else (room - disk) / room * 100,
                 "no data" if disk is None else f"{disk} GB free" + (f" of {room}" if room else ""),
                 "crit" if disk is not None and disk < DISK_LOW_GB else "warn" if disk is not None and disk < DISK_SHORT_GB else "")]
    out += ['<div class="alert">⚠ memory low</div>'] if free is not None and free < MEMORY_LOW_GB else []
    out += ['<div class="alert">⚠ disk nearly full: clean up (skill indemma-cleanup)</div>'] if disk is not None and disk < DISK_LOW_GB else []
    slots = one.get("slots") or {}
    limit, occupied = slots.get("limit"), slots.get("occupied")
    if (slots.get("waiting") and limit and occupied is not None and occupied < limit
            and slots.get("longest_wait", 0) >= STALL_MINUTES):
        out.append(f'<div class="alert">⚠ {slots["waiting"]} wait for a slot, the longest {slots["longest_wait"]} min, '
                   f'and {limit - occupied} of {limit} are unoccupied</div>')
    if slots:
        waiting = f', {slots["waiting"]} waiting for one' if slots.get("waiting") else ""
        use = f"{occupied} of {limit} slots" if limit and occupied is not None else "occupancy unavailable"
        out.append(meter("Slots", occupied / limit * 100 if limit and occupied is not None else None, use + waiting))
    return "".join(out)


def machines(board: dict, now: datetime.datetime) -> str:
    out = ['<section id="machines"><div class="section-head"><h2>Machines</h2>'
           '<a href="#machine-board" class="dim">slots, what runs and what waits: Landings</a></div><div class="machines">']
    for one in board["machines"]:
        at = status_store.moment(one["at"])
        if not status_board.live_machine(one, now):
            out.append(f'<div class="machine"><h3>{e(one.get("place") or one["machine"])}</h3>'
                       f'<div class="dim">{e(one["machine"])} · Offline · last seen {elapsed(at, now)}</div></div>')
            continue
        runs = one.get("runs", [])
        waits = sum("for" in run for run in runs)
        busy = ", ".join([f"{len(runs) - waits} running", f"{waits} waiting", status_board.plural(len(one.get("queue", [])), "package") + " queued",
                          *([] if not one.get("package") else ["held for a package until it lands" if one["package"].startswith("the machine is held") else "a package runs"])])
        out.append(f'<div class="machine"><h3>{e(one.get("place") or one["machine"])}</h3>'
                   f'<div class="dim">{e(one["machine"])} · seen {elapsed(at, now)}</div>{health(one, now)}'
                   f'<div class="dim">{e(busy)}</div></div>')
    if not board["machines"]:
        out.append('<div class="machine dim">no machine has written a snapshot yet</div>')
    out.append("</div></section>")
    return "".join(out)


def backlog_item(ticket: dict, live: bool = False, track: str = "") -> str:
    label = ticket["column"]
    track_bit = f' · <span class="dim">{e(track)}</span>' if track else ""
    return (f'<div class="busy-line"><span class="chip"><i style="background:{fill(ticket["column"])}"></i>{linked(ticket["id"])}</span> '
            f'{status_priority.control(ticket, live)} {e(status_board.ticket_title(ticket))} '
            f'<span class="dim">· {e(status_board.stage_label(label))}</span>{track_bit} {status_accept.goto(ticket.get("rooms", []))}'
            f'{status_accept.thumbs(ticket["id"], ticket.get("pictures", []), small=True)}</div>')


def tag(name: str) -> str:
    return f'<span class="tag">{e(name)}</span> ' if name else ""


def ticket_lane(ticket: dict, board: dict, now: datetime.datetime, flights: dict[str, list[str]], track: str = "", live: bool = False) -> str:
    created = board.get("created", {}).get(ticket["id"])
    first = now.timestamp() - LANE_DAYS * 86400
    left = 0.0 if not created else max(0.0, (created - first) / (LANE_DAYS * 86400) * 100)
    name = status_board.ticket_title(ticket) or "not on main"
    when = datetime.datetime.fromtimestamp(created).strftime("%Y-%m-%d") if created else "unknown"
    slices = flights.get(ticket["id"], [])
    info = [f'stage <b>{e(status_board.stage_label(ticket["column"]))}</b>', f"created {when}",
            f'owner {e(ticket.get("owner", "unassigned"))}']
    if assigned_track := ticket.get("assigned_track") or ticket.get("track"):
        info.append(f'track {e(assigned_track)}')
    if assignment := ticket.get("assignment"):
        who = status_store.clean_name(assignment.get("name") or assignment.get("session") or "")
        bits = [f'working session {e(who)}']
        if wt := ticket.get("worktree") or assignment.get("worktree"):
            bits.append(f'worktree {e(wt)}')
        if ticket.get("branch"):
            bits.append(e(ticket["branch"]))
        if assignment.get("started"):
            bits.append(f'since {e(assignment["started"])}')
        info.append(" · ".join(bits))
    info += [f'names {e(", ".join(ticket["mentions"]))}'] if ticket.get("mentions") else []
    info += [f'slices: {e(", ".join(slices))}'] if slices else []
    return (f'<details id="{key("lane", track, ticket["id"])}"><summary class="lane"><span><span class="chip"><i style="background:{fill(ticket["column"])}"></i>'
            f'{linked(ticket["id"])}</span> {e(name)} {status_priority.control(ticket, live)} {status_accept.goto(ticket.get("rooms", []))}</span>'
            f'<span class="time" title="created {when}; {e(status_board.stage_label(ticket["column"]))}"><i style="left:{left:.1f}%;right:0;background:{fill(ticket["column"])}"></i></span>'
            f'</summary><div class="info">{" · ".join(info)}<br>{e(ticket.get("goal", ""))}'
            f'{status_accept.thumbs(ticket["id"], ticket.get("pictures", []), small=True)}</div></details>')


def tracks(board: dict, now: datetime.datetime, live: bool = False) -> str:
    listed = status_board.tracks(board.get("goals", ""), board["records"])
    goals, topics = [t for t in listed if t["level"] == "goal"], [t for t in listed if t["level"] == "topic"]
    home = next((g for g in goals if "topics" in g["name"].lower()), goals[-1] if goals else None)
    found = listed
    handoffs = status_board.topic_handoffs(board["events"])
    flights: dict[str, list[str]] = {}
    for name, entry in status_board.slices(board["events"]).items():
        for ident in entry.get("tickets", []):
            flights.setdefault(ident, []).append(f'{name} ({entry["last"]["kind"]})')
    out = [f'<section id="tracks"><div class="section-head"><h2>Tracks and topics</h2><span class="dim">{LANE_DAYS}-day ticket timeline</span></div>']
    if not found:
        out.append('<p class="dim">The goals page names no track.</p>')
    def line(track: dict, inner: str = "") -> str:
        entry = handoffs.get(track["name"].casefold())
        handoff = f'<p class="note">{e(status_board.handoff_line(entry))}</p>' if entry else ""
        said = track["tickets"]
        order = ["closed", *reversed(STAGES), "assigned", "open", "unknown"]
        groups = [(c, sum(1 for t in said if t["column"] == c)) for c in order]
        marks = "".join(f'<i style="flex:{n};background:{fill(c)}" title="{status_board.stage_label(c)}: {n}"></i>' for c, n in groups if n)
        closed = sum(1 for t in said if t["column"] == "closed")
        bar = (f'<span class="bar">{marks}</span> '
               f'<span class="dim">{closed} of {len(said)} closed</span>') if said else '<span class="dim">no ticket of its own</span>'
        head = f'<b>{e(track["name"])}</b>' if track["level"] == "goal" else e(track["name"])
        active = [t for t in said if t["column"] != "closed"]
        finished = [t for t in said if t["column"] == "closed"]
        identity = track["level"] + track["name"]
        lanes = "".join(ticket_lane(t, board, now, flights, identity, live) for t in active)
        archive = (f'<details class="archive" id="{key("archive", track["level"], track["name"])}">'
                   f'<summary>Done / Archive <span class="dim">({len(finished)})</span></summary>'
                   + "".join(ticket_lane(t, board, now, flights, identity, live) for t in finished)
                   + '</details>')
        return (f'<details class="track" id="{key("track", track["level"], track["name"])}"><summary>{head} '
                f'<span class="dim">· {e(track["who"])}</span> {bar}</summary><div>{handoff}{lanes}{inner}{archive}</div></details>')

    for goal in goals:
        out.append(line(goal, "".join(line(topic) for topic in topics) if goal is home else ""))
    if not goals:
        out += [line(topic) for topic in topics]
    out.append('<div class="legend">' + "".join(f'<span><i style="background:{fill(c)}"></i>{e(c)}</span>' for c in ("open", "assigned", *PHASES, "closed"))
               + "</div></section>")
    return "".join(out)


def run_link(board: dict, ident: str, label: str = "Run log") -> str:
    if ident not in board.get("runs", {}) or not status_runs.RUN.fullmatch(ident):
        return ""
    return f' <a href="/run/{ident}" target="_blank" rel="noopener">{e(label)}</a>'


def run_history(board: dict) -> str:
    runs = board.get("runs", {})
    if not runs:
        return ""
    out = ['<section id="coordinator-runs"><h2>Coordinator runs</h2>']
    for n, (ident, row) in enumerate(sorted(runs.items(), key=lambda pair: pair[1]["at"], reverse=True)):
        if n == 8:
            out.append(f'<details id="older-runs"><summary>{len(runs) - n} earlier runs</summary>')
        work = " · ".join([*row["packages"], *dict.fromkeys(row["commits"])])
        out.append(f'<p>{run_link(board, ident, ident)} · {e(row["state"])} '
                   f'<span class="dim">{e(row["at"])}</span><br>{e(work)}</p>')
    if len(runs) > 8:
        out.append("</details>")
    return "".join(out) + "</section>"


def duration(seconds):
    minutes, seconds = divmod(max(0, int(seconds)), 60)
    if minutes < 1:
        return f"{seconds}s"
    if minutes < 60:
        return f"{minutes}m {seconds:02d}s"
    hours, minutes = divmod(minutes, 60)
    return f"{hours}h {minutes:02d}m"


def job_badge(label: str) -> str:
    return f'<span class="job-kind {e(label.lower().replace(" ", "-"))}">{e(label)}</span>' if label else ""


def job_line(label: str, head: str, text: str, state: str = "") -> str:
    return f'<div class="busy-line{f" run-{state}" if state else ""}">{job_badge(label)}<b>{e(head)}</b> {text}</div>'


def service_row(job: dict) -> str:
    said = f'{e(job["description"])} · {e(job["name"])} · up {duration(job["minutes"] * 60)}'
    return job_line(status_run_records.label("service"), "Background", said)


def slot_view(machine):
    slots = machine.get("slots") or {}
    out = []
    if slots.get("recent"):
        out.append('<details id="recent-slots-' + e(machine["machine"]) + '"><summary>Recent completed Godot slot runs</summary>')
        for run in slots["recent"]:
            out.append(f'<p>{e(run["at"].replace("T", " "))} · {run["seconds"]:g}s · exit {run["code"]} · {e(run["what"])}</p>')
        out.append("</details>")
    limit, used = slots.get("limit"), slots.get("occupied")
    if slots.get("waiting") and limit is not None and used is not None and used < limit:
        out.append('<p class="dim">Open slots can still be waiting on memory, load or a package reservation.</p>')
    return "".join(out)


def resources(board, now):
    out = ['<section id="queue-slots"><h2>Slots and wait times</h2>']
    for machine in board["machines"]:
        if not status_board.live_machine(machine, now):
            continue
        sampled = status_store.moment(machine.get("slots_at", machine["at"]))
        out.append(f'<h3>{e(machine["machine"])} · slots sampled {elapsed(sampled, now)}</h3>')
        out.append('<p class="dim">Only Godot work takes slots. A bake can run other steps with all slots open.</p>')
        out.append(slot_view(machine))
        _, background = status_board.job_groups(machine.get("jobs", []))
        if background:
            out.append(f'<details><summary>Background services ({len(background)})</summary>')
            out += [service_row(job) for job in background]
            out.append("</details>")
    return "".join(out) + "</section>"


def work_table(board: dict, rows: list[dict], part: str, label: str) -> str:
    if not rows:
        return '<p class="dim">None</p>'
    return (f'<div class="table-wrap"><table class="queue-table" aria-label="{e(label)}"><tbody>'
            + "".join(work_row(board, one, part) for one in rows) + '</tbody></table></div>')


def machine_board(board: dict, now: datetime.datetime) -> str:
    out = ['<section id="machine-board"><div class="section-head"><h2>Machines · what is running where</h2>'
           '<span class="dim">Only Godot work takes slots. A bake can run other steps with all slots open.</span></div><div class="machine-board">']
    for one in board["machines"]:
        name = one["machine"]
        out.append(f'<div class="machine" id="{key("board-machine", name)}"><h3>{e(one.get("place") or name)}</h3>')
        if not status_board.live_machine(one, now):
            out.append(f'<div class="dim">{e(name)} · Offline · last seen {elapsed(status_store.moment(one["at"]), now)}</div></div>')
            continue
        sampled = status_store.moment(one.get("slots_at", one["at"]))
        out.append(f'<div class="dim">{e(name)} · sampled {elapsed(sampled, now)}</div>')
        out.append(health(one, now))
        summary = status_machine.summary(one)
        out.append(f'<h4>What runs here{" · " + e(summary) if summary else ""}</h4>')
        out += [job_line(row.get("badge", ""), row["head"], linked(row["text"]), row["state"]) for row in status_machine.card(board, one)]
        queued = one.get("queue", [])
        if queued:
            out.append(f'<h4>Packages queued here · {len(queued)}</h4>'
                       + "".join(job_line(status_run_records.label("package"), "queued", linked(line), "waiting") for line in queued))
        out.append(slot_view(one))
        _, background = status_board.job_groups(one.get("jobs", []))
        inside = [service_row(job) for job in background]
        inside += [f'<div class="busy-line"><b>worktree</b> {e(w["name"])} <span class="dim">{e(w.get("branch", "?"))} · {w["dirty"]} changed file(s)</span></div>'
                   for w in one.get("worktrees", []) if w.get("dirty")]
        if inside:
            said = [status_board.plural(len(background), "background service")] if background else []
            said += ["worktrees with edits"] if len(inside) > len(background) else []
            out.append(f'<details id="{key("background", name)}"><summary class="dim">{", ".join(said)}</summary>'
                       + "".join(inside) + "</details>")
        out.append("</div>")
    if not board["machines"]:
        out.append('<div class="machine dim">no machine has written a snapshot yet</div>')
    return "".join(out) + "</div></section>"


def branch_activity(board, now):
    groups = status_board.branch_activity(board, now)
    out = ['<section id="branch-activity"><h2>Branch activity</h2>',
           '<p class="dim">Unmerged tips on origin and the board host. Activity comes from commits and board events. '
           'Quiet branches can be on hold. Only explicit landing requests enter Waiting.</p>']
    for machine in board["machines"]:
        if status_board.live_machine(machine, now) and machine.get("worktrees_at"):
            age = status_board.relative(status_store.moment(machine["worktrees_at"]), now)
            out.append(f'<p class="dim">{e(machine["machine"])} · tracked edits checked {e(age)}</p>')
    hours = status_board.SILENT_HOURS
    for group, label in (("recent", f"Active in the last {hours} hours"), ("quiet", f"Quiet for {hours}+ hours"),
                         ("edits", "Worktrees with tracked edits")):
        rows = groups[group]
        out.append(f'<details id="branches-{group}"><summary>{label} · {len(rows)}</summary>')
        for row in rows:
            if group == "edits":
                title = f'{row["machine"]} / {row["name"]} · {row.get("branch", "detached")}'
                detail = f'{row["dirty"]} changed file(s)'
            else:
                title = row["name"]
                at = datetime.datetime.fromtimestamp(row["seen"], datetime.timezone.utc)
                detail = " · ".join([*row["sources"], *row["tickets"], status_board.relative(at, now)])
            out.append(f'<div class="busy-line"><b>{e(title)}</b> <code>{e(row.get("sha", "")[:10])}</code> '
                       f'<span class="dim">{linked(detail)}</span></div>')
        out.append('</details>')
    return "".join(out) + "</section>"


def who_link(board: dict, one: dict) -> str:
    ident, name = one.get("session_id", ""), one.get("session", "")
    if not ident and name in ("", "unknown"):
        return '<span class="dim">no session recorded</span>'
    run = status_runs.run_id({"session": ident})
    if run and run in board.get("runs", {}) and status_runs.RUN.fullmatch(run):
        return f'<a href="/run/{e(run)}" target="_blank" rel="noopener">{e(name or run)}</a> <span class="dim">(coordinator run log)</span>'
    if status_transcript.UUID.fullmatch(ident):
        return f'<a href="/session/{e(ident)}" target="_blank" rel="noopener">{e(name or ident[:8])}</a> <span class="dim">(transcript)</span>'
    return f'<a href="#{e(key("session", ident or name))}">{e(name or ident)}</a>'


def ticket_line(one: dict) -> str:
    bits = [f'<a href="/ticket/{e(one["id"])}" target="_blank" rel="noopener"><b>{e(one["id"])}</b></a>']
    if one.get("priority"):
        bits.append(f'<span class="tag">{e(one["priority"])}</span>')
    if one.get("track"):
        bits.append(f'<span class="dim">{e(one["track"])}</span>')
    if one.get("title"):
        bits.append(e(one["title"]))
    return '<li>' + " · ".join(bits) + '</li>'


def timing(one: dict, part: str) -> str:
    took = duration(one["hours"] * 3600)
    if part == "landed":
        return f"{status_board.span(one['hours'])} ago"
    if part in (*status_board.WAITING_PARTS, "job queue"):
        return ("Queued " if part == "job queue" else "Waiting ") + took
    waiting = one.get("activity") == "Waiting"
    said = ("Waiting " if waiting else "Running ") + took
    usual = one.get("usual_minutes")
    if usual and not waiting:
        left = usual - one["hours"] * 60
        hint = f"about {status_board.span(left / 60)} left" if left > 1 else "longer than usual"
        said += f'<br><span class="dim">a {e(one.get("usual_kind", "job"))} usually takes {status_board.span(usual / 60)} · {hint}</span>'
    if one.get("wait_seconds"):
        said += f'<br><span class="dim">waited {duration(one["wait_seconds"])} for a slot</span>'
    return said


def work_row(board: dict, one: dict, part: str) -> str:
    label = status_run_records.label(one["kind"])
    verb = one.get("activity") or label
    head = job_badge(label) + f'<b>{e(verb)}</b>' + (f' {e(one["detail"])}' if one.get("detail") else "") + (f' · {e(one["moved"])}' if one.get("moved") else "")
    if one.get("landing"):
        head += (f' <span class="landing-kind {e(one["landing"]["kind"].replace(" ", "-"))}" title="{e(one["landing"].get("why", ""))}">'
                 f'{e(status_board.landing_mark(one["landing"]))}</span>')
    if one.get("members"):
        head += f' <span class="tag">{e(status_board.package_mark(one))}</span>'
    facts = one.get("ticket_facts", [])
    if facts:
        tickets = '<ul class="tickets">' + "".join(ticket_line(t) for t in facts) + '</ul>'
    else:
        about = (one.get("changes") or [""])[0] or ", ".join(one.get("branches", [])) or one.get("what", "")
        tickets = f'<div>{e(status_board.brief(about, 120))} <span class="dim">· no ticket named</span></div>'
    rows = [("Branch", ", ".join(one.get("branches", []))), ("Commit", one.get("sha", "")),
            ("Job", one.get("job", "")), ("Command", one.get("command", "")), ("Last log line", one.get("said", "")),
            ("Machine", one.get("machine", ""))]
    shown = "".join(f'<div><span class="dim">{e(label)}:</span> <code>{e(value)}</code></div>' for label, value in rows if value)
    details = f'<details><summary class="dim">Branch, commit and job</summary>{shown}</details>' if shown else ""
    return (f'<tr class="{e(one["kind"])}"><td class="dim">{timing(one, part)}</td><td>{head}{tickets}'
            f'<div class="dim">by {who_link(board, one)}</div>{package_members(one)}{details}</td></tr>')


def member_line(one: dict) -> str:
    return (f'<div class="busy-line"><b>{e(one["branch"])}</b> <code>{e(one["sha"][:10])}</code> '
            f'<span class="dim">{linked(" · ".join(status_board.member_bits(one)))}</span></div>')


def package_members(one: dict) -> str:
    if not one.get("members"):
        return ""
    return (f'<details id="{key("package", one["branches"][0])}"><summary>In this package · {len(one["members"])}</summary>'
            + "".join(map(member_line, one["members"])) + '</details>')


def landing_now(packages: list[dict], now: datetime.datetime) -> str:
    if not packages:
        return ""
    return (f'<div class="queue" id="landing-now"><h3>Landing now · {len(packages)}</h3>'
            + "".join(f'<details id="{key("landing-now", package["package"])}"><summary>{linked(status_board.landing_now_head(package, now))}</summary>'
                      + "".join(f'<div class="busy-line"><b>{e(name)}</b></div>' for name in package["branches"]) + "</details>"
                      for package in packages) + "</div>")


def ticket_page(board: dict, ident: str, read=None) -> bytes | None:
    row = status_board.task_index.by_id(board.get("records", [])).get(ident)
    if not row:
        return None
    ident = row["id"]
    text = read(row) if read else ""
    events = [one for one in board.get("events", []) if ident in (one.get("ticket"), one.get("about"))
              or ident in str(one.get("text", ""))][-30:]
    assignment = row.get("assignment") or {}
    track = row.get("assigned_track") or status_board.task_index.assigned_track(row)
    facts = [("Priority", row.get("priority", "")), ("Status", row.get("status", "")),
             ("Track", track),
             ("Stage", status_board.stage_label(status_board.column(row)) if row.get("stage") else ""),
             ("Assigned", row.get("owner", "")),
             ("Session", status_store.clean_name(assignment.get("name") or assignment.get("session") or "")),
             ("Worktree", str(row.get("worktree") or assignment.get("worktree") or "")),
             ("Branch", str(row.get("branch", ""))),
             ("Stage note", str(row.get("stage_note", ""))),
             ("Landed", str(row.get("landed", ""))),
             ("Record", row.get("path", ""))]
    head = "".join(f'<div><span class="dim">{e(label)}:</span> {e(value)}</div>' for label, value in facts if value)
    history = "".join(f'<li><span class="dim">{e(one.get("at", ""))} · {e(one.get("kind", ""))} · '
                      f'{e(one.get("name") or one.get("session", ""))}</span> {e(str(one.get("text") or one.get("stage") or ""))[:400]}</li>'
                      for one in reversed(events))
    body = (f'<!doctype html><html lang="en"><meta charset="utf-8"><title>{e(ident)}</title>'
            f'<style>body{{font:15px/1.45 system-ui,sans-serif;max-width:60rem;margin:1.5rem auto;padding:0 1rem}}'
            f'.dim{{color:#666}}pre{{white-space:pre-wrap;background:#f6f6f6;padding:1rem;border-radius:6px}}</style>'
            f'<h1>{e(row.get("title", ident))}</h1>{head}'
            f'<h2>Board history</h2><ul>{history or "<li class=dim>None</li>"}</ul>'
            f'<h2>Record</h2><pre>{e(text)}</pre></html>')
    return body.encode()


def landing_queue(board: dict, now: datetime.datetime, found: dict | None = None) -> str:
    found = status_board.queue(board, now) if found is None else found
    places = status_board.named_places(board, now)
    plain = [package for package in places["plan"] if not package.get("bake")]
    baked = [package for package in places["plan"] if package.get("bake")]
    normal, waiting = found["waiting"], found[status_board.BAKE_PART]
    count = lambda packages, rows: len(rows) + sum(len(package["rows"]) for package in packages)
    window = e(status_board.landing_kind.window(now)["label"])
    out = [f'<section id="landing"><div class="section-head"><h2>Waiting to land · {count(places["plan"], normal + waiting)}</h2>'
           f'<span class="dim">Planned packages first, then hand-overs by how long they wait</span></div>',
           f'<p class="landing-gate">{linked(status_landings.gate_line(board, now))}</p>', landing_now(places["landing now"], now),
           '<div class="queues">',
           f'<div class="queue" id="normal-queue"><h3>Without a bake · {count(plain, normal)}</h3>',
           planned(plain, now) + (work_table(board, normal, "waiting", "waiting to land without a bake") if normal or not plain else ""),
           f'</div><div class="queue" id="bake-queue"><h3>Bake · {count(baked, waiting)}</h3>',
           f'<div class="queue-group"><h4>Next bake · {count(baked, [])} <span class="dim">· window {window}</span></h4>',
           planned(baked, now) if baked else '<p class="dim">No bake package planned yet</p>',
           f'</div><div class="queue-group"><h4>Waiting · {len(waiting)} <span class="dim">· handed over, in no planned package</span></h4>',
           work_table(board, waiting, "waiting", "waiting for a bake") + "</div></div></div>"]
    return "".join(out) + named_in_requests(places) + not_handed_over(places, now) + "</section>"


def place_line(one: dict, now: datetime.datetime) -> str:
    return (f'<div class="busy-line"><b>{e(one["branch"])}</b> <code>{e(one["sha"][:10])}</code> '
            f'<span class="dim">{linked(" · ".join(status_board.place_bits(one, now)))}</span></div>')


def planned(packages: list[dict], now: datetime.datetime) -> str:
    return "".join(f'<details open id="{key("plan", package["package"])}"><summary>{linked(status_board.plan_head(package))}</summary>'
                   + "".join(place_line(one, now) for one in package["rows"])
                   + "".join(map(member_line, package["members"])) + "</details>" for package in packages)


def named_in_requests(places: dict) -> str:
    return (f'<details id="named-in-requests"><summary>Named in a request, read it · {len(places["named"])}</summary>'
            + "".join(f'<div class="busy-line"><b>{e(one["branch"])}</b> <code>{e(one["sha"][:10])}</code> '
                      f'<span class="dim">{e(one["by"])} · {e(one["request"].get("id", ""))} · {linked(one["excerpt"])}</span></div>' for one in places["named"]) + "</details>")


def not_handed_over(places: dict, now: datetime.datetime) -> str:
    left, inside = places["not handed over"], status_board.inside_lines(places)
    return (f'<details id="not-handed-over"><summary>Not handed over · {len(left)}</summary>'
            + "".join(place_line(one, now) for one in left)
            + (f'<p class="dim">and {places["older"]} older</p>' if places["older"] else "")
            + "".join(f'<p class="dim">{e(line)}</p>' for line in inside) + "</details>")


LABELS = {"question": "Question", "reply": "Reply", "answer": "Answer", "note": "Note", "message": "Message",
          **{kind: said.capitalize() for kind, said in status_messages.ANSWERS.items()}}


def words(text: str, ident: str = "") -> str:
    if len(text) <= LONG_TEXT:
        return f'<p class="entry-text">{linked(text)}</p>'
    cut = text[:LONG_TEXT].rsplit(" ", 1)[0]
    return f'<details class="long" id="{key("long", ident)}"><summary class="entry-text">{linked(cut)} …</summary><p class="entry-text">{linked(text)}</p></details>'


SESSION_ID = re.compile(r"\b([0-9a-f]{8})-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b")


def short(name: str) -> str:
    return SESSION_ID.sub(r"\1", name)


def sender(entry: dict, tags: dict[str, str]) -> str:
    if status_messages.mine(entry, {"session": ""}):
        return "you"
    return f'{tag(tags.get(entry.get("machine", ""), ""))}{e(short(status_messages.sender_of(entry)))}'


def answer_box(entry: dict) -> str:
    parent = e(entry["id"])
    wanted = [*entry.get("options", []), "You decide", "Already decided"]
    picks = "".join(f'<button type="button" data-pick="{e(choice)}" data-parent="{parent}" data-kind="answer">{e(choice)}</button>'
                    for choice in dict.fromkeys(wanted))
    return (f'<form class="inline" data-parent="{parent}" data-kind="answer" autocomplete="off"><div class="row">{picks}</div>'
            f'<div class="row"><input name="text" maxlength="{MAX_TEXT}" placeholder="Your answer" '
            f'aria-label="Answer to {parent}"><button type="submit">Submit</button>'
            '<span class="said dim" aria-live="polite"></span></div></form>')


def entry_card(entry: dict, now: datetime.datetime, unread: frozenset = frozenset(), live: bool = False,
               tags: dict[str, str] | None = None, scope: str = "") -> str:
    tags = tags or {}
    kind = entry.get("type", entry["kind"])
    label = LABELS.get(kind, kind.capitalize())
    if status_messages.recipient(entry) == status_messages.EVERYONE and kind == "message":
        label = "Broadcast"
    if entry.get("request"):
        label = "Request · " + entry.get("resolution", {}).get("state", "pending")
    fresh = entry.get("id") in unread
    address = f" → {e(short(entry.get('address', entry['to'])))}" if entry.get("to") else ""
    topic = status_messages.topic_of(entry)
    topic_line = f'<span>{e(topic)}</span>' if not entry.get("parent") else ""
    about = f'<span>{e(entry["about"])}</span>' if entry.get("about") and entry["about"] != topic else ""
    badge = '<span class="new">new</span>' if fresh else ""
    action = ""
    asked = kind == "question" and "answer" not in entry and status_messages.waits_on_user(entry)
    if live and entry.get("id") and not asked:
        action = (f'<button type="button" class="quiet" data-respond="reply" data-parent="{e(entry["id"])}" '
                  f'data-who="{e(status_messages.sender_of(entry))}">Reply</button>')
    if (live and entry.get("id") and entry.get("request") and not entry.get("checkpoint")
            and entry.get("resolution", {}).get("state") not in ("done", "superseded")):
        action += f'<button type="button" class="quiet" data-resolve="{e(entry["id"])}">Handled</button>'
    out = [f'<article class="entry kind-{e(kind)}{" unread" if fresh else ""}" title="{e(entry.get("id", ""))}"><div class="entry-meta">{badge}<b>{e(label)}</b>'
           f'<span>{sender(entry, tags)}{address}</span>{topic_line}{about}'
           f'{elapsed(status_store.moment(entry["at"]), now)}{action}</div>{words(entry.get("text", ""), scope + key("message", entry.get("id", ""), entry["at"], entry.get("machine", ""), entry.get("to", "")))}']
    if entry.get("request") and (update := entry.get("resolution", {}).get("text")):
        out.append(f'<p class="dim">{e(status_board.brief(update, LONG_TEXT))}</p>')
    choices = entry.get("options", [])
    if choices:
        out.append('<ol class="options">')
        for at, choice in enumerate(choices):
            recommended = ' <b>Recommended</b>' if at == 0 else ""
            out.append(f'<li>{e(choice)}{recommended}</li>')
        out.append("</ol>")
    if live and entry.get("id") and asked:
        out.append(answer_box(entry))
    if entry["responses"]:
        cards = [entry_card(reply, now, unread, live, tags, scope + entry.get("id", "") + "-") for reply in entry["responses"]]
        early, late = cards[:-REPLIES_SHOWN], cards[-REPLIES_SHOWN:]
        new = " open" if any(holds(reply, unread) for reply in entry["responses"][:-REPLIES_SHOWN]) else ""
        folded = (f'<details id="{key("replies", scope, entry.get("id", ""))}"{new}><summary>{len(early)} earlier</summary>{"".join(early)}</details>'
                  if early else "")
        out.append('<div class="responses">' + folded + "".join(late) + "</div>")
    out.append("</article>")
    return "".join(out)


def feed(entries: list[dict], now: datetime.datetime, unread: frozenset = frozenset(), live: bool = False,
         tags: dict[str, str] | None = None, scope: str = "") -> str:
    return '<div class="feed">' + "".join(entry_card(entry, now, unread, live, tags, scope) for entry in entries) + "</div>"


def send_form(receivers: list[tuple[str, str]], live: bool) -> str:
    if not live:
        return ""
    options = "".join(f'<option value="{e(name)}"' + (f' label="{e(said)} · {e(name)}">' if said else ">") for name, said in receivers)
    return ('<dialog class="send-dialog" id="send-dialog" aria-label="Send a message"><form id="send" class="send" autocomplete="off">'
            '<div class="dialog-head"><h3>Send a message</h3><button type="button" class="quiet" data-close aria-label="Close">Close</button></div>'
            '<p class="replying" hidden><span></span> <button type="button" class="quiet" data-cancel>Cancel</button></p>'
            '<input type="hidden" name="parent"><input type="hidden" name="kind">'
            '<label class="to">To <input name="to" list="receivers" maxlength="80" required '
            'placeholder="Session, role, machine or all"></label>'
            f'<datalist id="receivers">{options}</datalist>'
            '<div class="two"><label>Topic <input name="topic" maxlength="80" placeholder="optional"></label>'
            '<label>About <input name="about" maxlength="80" placeholder="Ticket or branch"></label></div>'
            f'<label>Text <textarea name="text" rows="5" maxlength="{MAX_TEXT}" required></textarea></label>'
            '<label class="request-toggle"><input type="checkbox" name="request" value="on"> Track as a request until handled</label>'
            '<div class="row"><button type="submit">Send</button><span class="said dim" aria-live="polite"></span></div>'
            '<p class="dim">Sent as you on the status board. Esc closes this window; what you typed stays.</p></form></dialog>')


def receivers_of(board: dict, now: datetime.datetime) -> list[tuple[str, str]]:
    found = {status_messages.EVERYONE: "", "coordinator": ""}
    for one in status_board.sessions_of(board, now):
        found.update({n: one["tag"] for n in (one.get("name"), one.get("role")) if n and len(n) <= 80 and "\n" not in n})
        if one.get("id"):
            found[one["id"]] = one["tag"] + " · " + status_board.session_name(one)
    since = now - datetime.timedelta(hours=status_board.OFFLINE_HOURS)
    found.update({h["role"]: "" for h in board["events"] if h["kind"] == "hello" and h.get("role")
                  and h["role"] not in found and status_store.moment(h["at"]) >= since})
    found.update({m["machine"]: status_board.machine_tag(m.get("place", "")) for m in board["machines"]})
    return sorted((name, said) for name, said in found.items() if name)


def holds(entry: dict, idents: frozenset) -> bool:
    return entry.get("id") in idents or any(holds(reply, idents) for reply in entry["responses"])


def split_threads(messages: status_messages.Messages, unread: frozenset) -> tuple[list[dict], list[dict], list[dict]]:
    top = messages.threads()
    reports = {}
    for entry in reversed(top):
        if entry["kind"] in ("note", "topic") and entry.get("actor") != "tool":
            reports[status_messages.topic_of(entry).casefold()] = entry
    said = [entry for entry in top if entry["kind"] not in ("note", "topic") and entry.get("actor") != "tool"][:THREADS_SHOWN]
    placed = {id(entry) for entry in [*said, *reports.values()]}
    recent = [entry for entry in top if id(entry) in {id(one) for one in said} or (id(entry) not in placed and holds(entry, unread))]
    shown = placed | {id(entry) for entry in recent}
    return recent, sorted(reports.values(), key=lambda entry: entry["at"], reverse=True), [entry for entry in top if id(entry) not in shown]


def mentions(entry: dict, query: str) -> bool:
    said = " ".join(str(entry.get(name, "")) for name in ("text", "topic", "about", "ticket", "to", "address", "name", "session", "id"))
    said += " ".join(["", *map(str, entry.get("options", [])), str(entry.get("resolution", {}).get("text", ""))])
    return query in said.casefold() or any(mentions(reply, query) for reply in entry["responses"])


def older(events: list[dict], now: datetime.datetime, query: str, show: int, tags: dict[str, str]) -> str:
    messages = status_messages.threads_of(events)
    unread = frozenset(m["id"] for m in status_messages.unread_for_user(events, now) if m.get("id"))
    query = query.strip().casefold()
    found = [entry for entry in messages.threads() if mentions(entry, query)] if query else split_threads(messages, unread)[2]
    if not found:
        return '<p class="dim">No messages found.</p>'
    left = len(found) - show
    more = f'<button type="button" class="quiet" data-more="{show + OLDER_PAGE}">{left} more</button>' if left > 0 else ""
    return feed(found[:show], now, unread, live=True, tags=tags, scope="older") + more


def comms(messages: status_messages.Messages, unread: frozenset, now: datetime.datetime, live: bool,
          tags: dict[str, str] | None = None) -> str:
    recent, reports, rest = split_threads(messages, unread)
    readable = [i for i in unread if not messages.by_id.get(i, {}).get("type") == "question"]
    mark = (f'<button type="button" class="quiet" data-ack="{e(" ".join(sorted(readable)[:MAX_IDS]))}">Mark {len(readable)} read</button>'
            if live and readable else "")
    compose = '<button type="button" class="compose" data-compose>New message</button>' if live else ""
    out = [f'<section id="comms"><div class="section-head"><h2>Messages</h2><div class="comms-tools">{mark}{compose}</div></div>',
           '<p class="dim">Sending works on the served page: tools/status.py open.</p>' if not live else "", '<div class="threads">',
           feed(recent, now, unread, live, tags, "comms") if recent else '<p class="dim">No conversation yet.</p>']
    if reports:
        out.append(f'<details id="latest-reports"><summary>Latest report per topic ({len(reports)})</summary>'
                   + feed(reports, now, unread, live, tags, "reports") + '</details>')
    out.append("</div></section>")
    if live:
        out.append('<section id="comms-older"><details id="older-messages"><summary>Search and older messages</summary>'
                   '<input type="search" data-older-search aria-label="Search all messages" placeholder="Topic, session, ticket or text">'
                   '<div data-older></div><p data-older-said class="dim" role="status"></p></details></section>')
    elif rest:
        out.append(f'<p class="dim">{len(rest)} older: <code>tools/status.py inbox --all</code></p>')
    return "".join(out)


def ticket_waits(found: dict, scope: str, live: bool = False) -> str:
    labels = {"questions": "Tickets with questions", "to check": "Verified by pictures", "to decide": "Blocked on your decision"}
    out = []
    for kind, rows in found.items():
        if not rows:
            continue
        out.append(f'<details id="{key(scope, kind)}"{" open" if kind == "questions" else ""}><summary>{e(labels[kind])} '
                   f'<span class="dim">· {len(rows)}</span></summary>')
        for row in sorted(rows, key=lambda r: (r.get("priority", "P9"), r["id"])):
            out.append(f'<div class="info"><span class="chip">{linked(row["id"])}</span> {status_priority.control(row, False)} '
                       f'{e(status_board.ticket_title(row))} · {e(row.get("owner", "unassigned"))} {status_accept.goto(row.get("rooms", []))}'
                       f'{status_accept.thumbs(row["id"], row.get("pictures", []), small=True)}'
                       + "".join(f"<br>{e(q)}" for q in row.get("asked", [])) + "</div>")
        out.append("</details>")
    return "".join(out)


def waits(for_user: list[dict], now: datetime.datetime, unread: frozenset = frozenset(), live: bool = False,
          tags: dict[str, str] | None = None) -> str:
    if not for_user:
        return ""
    out = ['<section id="waits-on-you" class="waits"><div class="section-head"><h2>Questions from sessions</h2>'
           f'<span class="dim">{len(for_user)}</span></div>', feed(for_user, now, unread, live, tags, "waits")]
    if not live:
        out.append('<div class="info">Answer in a terminal with <code>tools/status.py answer ID TEXT</code>.</div>')
    return "".join(out) + "</section>"


def acceptance(board: dict, live: bool) -> str:
    out = ['<section id="accept" class="waits"><div class="section-head"><h2>For you to check or decide</h2>'
           '<span class="dim">Click a picture to enlarge it</span></div>']
    if board.get("accept") is not None:
        asked = {r["id"]: r["asked_priority"] for r in board["records"] if r.get("asked_priority")}
        out.append(status_accept.view(board["accept"], board["events"], live,
                                      lambda one: status_priority.control({**one, "asked_priority": asked.get(one["id"], "")}, False)))
    else:
        out.append(ticket_waits(status_board.waits_on_user(board["records"]), "accept", live) or '<p class="dim">Nothing waiting on you.</p>')
    out.append("</section>")
    return "".join(out)


def package_marks(events: list[dict]) -> dict[str, dict]:
    marks: dict[str, dict] = {}
    for event in events:
        if event["kind"] == "landed":
            commit = str(event.get("landed") or event.get("sha") or "")[:10]
            if commit:
                marks.setdefault(commit, {"machine": event.get("machine", ""), "failed": 0, "started": event["at"]})
        if event["kind"] != "package" or not event.get("package"):
            continue
        step = event.get("step", "")
        mark = marks.setdefault("package:" + event["package"], {"failed": 0, "started": event["at"]})
        if step.startswith("FAILED"):
            mark["failed"] += 1
        elif step.startswith("LANDED "):
            marks[step.split()[1][:10]] = {**mark, "machine": event.get("machine", ""), "landed": event["at"]}
            marks.pop("package:" + event["package"], None)
    return marks


def landed_list(board: dict, now: datetime.datetime, rows: int) -> str:
    found = board.get("landings", [])
    today = now.astimezone().date()
    days = [today - datetime.timedelta(days=n) for n in range(FLIGHT_DAYS - 1, -1, -1)]
    per = {day: 0 for day in days}
    for package in found:
        day = datetime.datetime.fromtimestamp(package["at"]).astimezone().date()
        if day in per:
            per[day] += len(package["branches"])
    most = max(per.values(), default=0) or 1
    places = {m["machine"]: m.get("place") or m["machine"] for m in board["machines"]}
    marks = package_marks(board.get("events", []))
    out = [f'<section id="landings"><div class="section-head"><h2>Landed</h2>'
           f'<span class="dim">Named branches per day · last {FLIGHT_DAYS} days</span></div><div class="days">']
    for day in days:
        n = per[day]
        label = str(n) if n and (n == most or day == today) else ""
        out.append(f'<div title="{day.isoformat()}: {n} branch(es) landed">{label}<i style="height:{n / most * 82:.1f}%"></i></div>')
    out.append('</div><div class="dates">' + "".join(f"<span>{day.strftime('%d')}</span>" for day in days) + "</div>")
    out.append('<div class="table-wrap"><table aria-label="Landed"><thead><tr><th scope="col">Landed</th>'
               '<th scope="col">Package</th><th scope="col">Marks</th><th scope="col">Changes</th></tr></thead><tbody>')
    for package in list(reversed(found))[:rows]:
        when = elapsed(datetime.datetime.fromtimestamp(package["at"], datetime.timezone.utc), now)
        links = "".join(run_link(board, ident) for ident in status_runs.related(board.get("runs", {}), package))
        changes = package.get("changes", [])
        summary = changes[0] if changes else ", ".join(package["branches"]) or " ".join(package["tickets"]) or "Pipeline update"
        mark = marks.get(package["sha"][:10], {})
        bits = [f'<span title="where it landed">{e(places.get(mark["machine"], mark["machine"]))}</span>'] if mark.get("machine") else []
        bits.append(f'<span>{e(status_board.plural(len(package["branches"]), "branch"))}</span>')
        bits += [f'<span>{e(status_board.plural(len(package["tickets"]), "ticket"))}</span>'] if package["tickets"] else []
        if mark.get("landed") and mark.get("started"):
            took = (status_store.moment(mark["landed"]) - status_store.moment(mark["started"])).total_seconds()
            bits.append(f'<span title="from its first start to the landing">took {e(duration(took))}</span>')
        bits += [f'<span class="failed">failed {mark["failed"]}\u00d7 and resumed</span>'] if mark.get("failed") else []
        bits += ['<span>pictures</span>'] if package.get("shots") else []
        out.append(f'<tr><td class="dim">{when}</td><td><b>{e(package["package"] or "—")}</b> <span class="dim">{e(package["sha"][:10])}</span>{links}</td>'
                   f'<td><div class="landed-marks">{"".join(bits)}</div></td>'
                   f'<td><details id="{key("landed", package["sha"], package["package"])}"><summary>{e(summary)}'
                   f'{f" <span class=dim>+{len(changes) - 1} more</span>" if len(changes) > 1 else ""}</summary>'
                   f'<div class="info">{"<br>".join(e(c) for c in changes[1:])}<br><b>branches</b> {e(", ".join(package["branches"]))}'
                   f'<br><b>tickets</b> {e(" ".join(package["tickets"]) or "none")}</div></details></td></tr>')
    if not found:
        out.append('<tr><td class="dim" colspan="4">No recent landings.</td></tr>')
    out.append("</tbody></table></div></section>")
    return "".join(out)


TABS = (("overview", "Overview"), ("topics", "Topics"), ("communication", "Messages"),
        ("acceptance", "For you"), ("landed", "Landings"))


SELECTED = ' aria-selected="true"'
PAGES = (("/usage", "usage", "Token usage"), ("/play", "play", "Play tests"))


def nav(counts: dict[str, int], live: bool, here: str = "") -> str:
    out = ['<nav class="tabs" role="tablist" aria-label="Views">']
    for name, label in TABS:
        badge = f' <span class="count">{counts[name]}</span>' if counts.get(name) else ""
        target = f"/#{name}" if here else f"#{name}"
        out.append(f'<a role="tab" href="{target}" data-tab="{name}">{e(label)}{badge}</a>')
    if live:
        out += [f'<a href="{path}"{SELECTED if name == here else ""}>{e(label)}</a>' for path, name, label in PAGES]
        if not here:
            out.append('<button type="button" data-layout-editor>Layout editor</button>'
                       '<span class="dim" role="status" data-layout-status></span>')
    return "".join(out) + "</nav>"


def panel(name: str, parts: list[str]) -> str:
    hidden = "" if name == TABS[0][0] else " hidden"
    return f'<div class="tab-panel" id="panel-{name}" role="tabpanel"{hidden}>' + "".join(parts) + "</div>"


def decisions_of(board: dict) -> tuple[int, set[str], list[dict]]:
    messages = status_messages.threads_of(board["events"])
    for_user = [q for q in messages.open_questions() if status_messages.waits_on_user(q)]
    accepted = board.get("accept")
    if accepted is not None:
        left = status_accept.pending(accepted, board["events"])
        decisions = {t["id"] for t in left["tickets"]}
        decisions.update(t["id"] for q in left["questions"] for t in q["items"] if t["id"] not in left["marks"])
        return len(left["tickets"]) + len(left["questions"]), decisions, for_user
    decisions = {t["id"] for rows in status_board.waits_on_user(board["records"]).values() for t in rows}
    return len(decisions), decisions, for_user


def for_you(board: dict, now: datetime.datetime, live: bool, for_user: list[dict], unread: frozenset = frozenset(),
            tags: dict[str, str] | None = None, blockers: list[dict] | None = None) -> str:
    return "".join((waits(for_user, now, unread, live, tags), acceptance(board, live),
                    status_overview.issues(board, now, live, blockers)))


def for_you_part(board: dict, now: datetime.datetime, token: str) -> str:
    live = bool(token)
    board = {**board, "records": status_priority.annotate(board["records"], board["events"])}
    waiting, _, for_user = decisions_of(board)
    blockers = status_overview.user_blockers(board, now)
    unread = frozenset(m["id"] for m in status_messages.unread_for_user(board["events"], now) if m.get("id"))
    body = for_you(board, now, live, for_user, unread, status_board.tags_of(board["machines"]), blockers)
    return json.dumps({"html": body, "count": waiting + len(for_user) + len(blockers)})


def page(board: dict, now: datetime.datetime, rows: int = 12, collected: datetime.datetime | None = None,
         paused: bool = False, token: str = "") -> str:
    live = bool(token)
    board = status_board.with_tracks({**board, "work": status_work.requests(board["events"])})
    board = {**board, "records": status_priority.annotate(board["records"], board["events"])}
    messages = status_messages.threads_of(board["events"])
    unread = frozenset(m["id"] for m in status_messages.unread_for_user(board["events"], now) if m.get("id"))
    waiting, decisions, for_user = decisions_of(board)
    blockers = status_overview.user_blockers(board, now)
    board.update(decision_ids=decisions, user_questions=for_user,
                 ticket_checks=status_workers.ticket_checks(board, (board.get("workers") or {}).get("jobs", [])),
                 aliases=status_board.topic_aliases(status_board.tracks(board.get("goals", ""), board["records"])),
                 topic_jobs=status_worker_ui.topic_jobs(board.get("workers") or {}, now.timestamp()))
    wanted = waiting + len(for_user) + len(blockers)
    counts = {"acceptance": wanted, "communication": len(unread)}
    tags = status_board.tags_of(board["machines"])
    found = status_board.queue(board, now)
    out = ["<!DOCTYPE html>", '<html lang="en"><head><meta charset="utf-8">',
           '<meta name="viewport" content="width=device-width, initial-scale=1">',
           f'<meta name="page-token" content="{e(token)}">',
           "<title>Indemma status</title>", f"<style>{STYLE}{status_accept.STYLE}{status_priority.STYLE}{status_worker_ui.STYLE}</style></head>"]
    out.append(f'<body data-refresh="{RELOAD_SECONDS}">' if collected and not paused else "<body>")
    out += ['<header><div class="shell" data-part id="head"><div class="heading"><div><h1>Indemma status</h1>',
            f'<p class="dim">Main <code>{e(board["main"])}</code> · {"Read " + elapsed(collected, now) if collected else "Snapshot " + e(now.astimezone().strftime("%Y-%m-%d %H:%M %Z"))}</p></div>']
    if collected:
        mode = ('Refresh paused · <a href="/" data-keep-tab>Resume</a>' if paused
                else f'Updates every {RELOAD_SECONDS} s · <a href="/?pause" data-keep-tab>Pause</a>')
        option = '<input type="hidden" name="pause">' if paused else ""
        out.append(f'<div class="refresh"><span class="dim">{mode}</span><form action="/" data-keep-tab>{option}'
                   '<button id="refresh" type="submit" name="now">Refresh now</button></form></div>')
    out.append('</div>' + nav(counts, live) + '</div></header><main class="shell">')
    notes = ['<div data-part id="notes">' + "".join(f'<p class="note">{e(note)}</p>' for note in board["notes"]) + "</div>"]
    out.append(panel("overview", [status_overview.service_line(board, now, wanted), *notes, machines(board, now),
                                  tickets_widget(board, OVERVIEW_KINDS, "ticket-states", "Ticket states"),
                                  status_overview.work(board, now),
                                  status_overview.session_stats(board, now)]))
    bodies = {
        "acceptance": [for_you(board, now, live, for_user, unread, tags, blockers)],
        "communication": [comms(messages, unread, now, live, tags)],
        "landed": [tickets_widget(board), landing_queue(board, now, found), machine_board(board, now), landed_list(board, now, rows),
                   branch_activity(board, now), run_history(board)],
        "topics": [status_work.overview(board, live, status_overview.key), tickets(board, now, live), status_overview.topics(board, now, live=live),
                   '<details id="ticket-timelines"><summary>Ticket timelines</summary>', tracks(board, now, live), '</details>',
                   status_topic.details(board, now, live)]}
    out.extend(panel(name, bodies[name]) for name, _ in TABS[1:])
    out.append(f"</main>{send_form(receivers_of(board, now), live)}<script>{status_post.SCRIPT}{SCRIPT}{status_accept.SCRIPT}{status_priority.SCRIPT}{status_worker_ui.SCRIPT}</script></body></html>")
    return "\n".join(out) + "\n"


def readable(events: list[dict], now: datetime.datetime) -> frozenset:
    return frozenset(m["id"] for m in status_messages.unread_for_user(events, now) if m.get("id") and m.get("type") != "question")


def send(data: dict, write=status_store.append, unread: frozenset = frozenset(), sync=status_store.sync,
         board: dict | None = None) -> tuple[int, str]:
    if data.get("action") == "resolve":
        if not isinstance(data.get("id"), str) or not IDENT.fullmatch(data["id"]):
            return 400, "invalid request ID"
        try:
            written = status_messages.resolve(data["id"], "done", as_user=True, write=write)
        except ValueError as error:
            return 400, str(error)
        return (200, "request handled") if written else (500, "not written")
    if data.get("action") == "ack":
        ids = data.get("ids")
        if not isinstance(ids, list) or not 0 < len(ids) <= MAX_IDS or not all(isinstance(i, str) and i in unread for i in ids):
            return 400, "only your unread messages can be marked read"
        return (200, f"{len(ids)} marked read") if status_messages.ack(ids, as_user=True, write=write) else (500, "not written")
    fields = {k: data.get(k) for k in ("text", "to", "topic", "about", "parent", "kind")}
    if not all(v is None or isinstance(v, str) for v in fields.values()):
        return 400, "a field is not text"
    text, to, topic, about, parent, kind = ((v or "").strip() for v in fields.values())
    if not text:
        return 400, "write something first"
    if len(text) > MAX_TEXT or not all(NAME.fullmatch(word) for word in (topic, about) if word):
        return 400, f"the text is over {MAX_TEXT} characters or a field is not one line"
    if parent:
        if kind not in ("answer", "reply") or not IDENT.fullmatch(parent):
            return 400, "unknown reply"
        try:
            written = status_messages.respond(kind, parent, text, as_user=True, write=write, sync=sync)
        except ValueError as error:
            return 400, str(error)
    else:
        if not NAME.fullmatch(to):
            return 400, "name a receiver: a session, a role, a machine or all"
        if data.get("request") is not None and (not isinstance(data["request"], (str, bool)) or data["request"] not in ("", "on", True, False)):
            return 400, "invalid request flag"
        known = board or {}
        try:
            send_to = status_messages.address(to, known.get("events", []), known.get("machines", []), status_store.now())
        except LookupError:
            send_to = to
        except ValueError as error:
            return 400, str(error)
        label = to if send_to != to else ""
        written = status_messages.post(send_to, text, topic, about, as_user=True, write=write,
                                       request=data.get("request") in ("on", True), named=label)
    return (200, f"sent {written['id']}") if written else (500, "the message could not be written")


def host_allowed(host: str, port: int) -> bool:
    name, _, said = host.rpartition(":")
    if said != str(port) or not name:
        return False
    if name == "localhost":
        return True
    try:
        ipaddress.ip_address(name[1:-1] if name.startswith("[") and name.endswith("]") else name)
    except ValueError:
        return False
    return True


def same_event(event: dict) -> str:
    return json.dumps(event, sort_keys=True)


class LayoutEditorError(RuntimeError):
    pass


def layout_editor_answers(port: int) -> bool | None:
    connection = http.client.HTTPConnection("127.0.0.1", port, timeout=0.5)
    try:
        connection.request("GET", "/health")
        reply = connection.getresponse()
        body = reply.read()
    except ConnectionRefusedError:
        return None
    except TimeoutError:
        return False
    except OSError:
        return None
    except http.client.HTTPException:
        return False
    finally:
        connection.close()
    if reply.status != 200:
        return False
    try:
        data = json.loads(body)
    except ValueError:
        return False
    return isinstance(data, dict) and data.get("editor") == "layout-editor"


def launch_layout_editor(layout=None, port: int = LAYOUT_EDITOR_PORT, timeout: float = LAYOUT_EDITOR_START_SECONDS) -> str:
    import subprocess
    import sys
    from pathlib import Path

    url = f"http://127.0.0.1:{port}/"
    with LAYOUT_EDITOR_LOCK:
        answering = layout_editor_answers(port)
        if answering is True:
            return url
        if answering is False:
            raise LayoutEditorError(f"Port {port} is already used by something other than the layout editor.")
        layout_path = layout or status_store.storage() / "layout-editor/layout-all.json"
        try:
            process = subprocess.Popen(
                [sys.executable, str(Path(__file__).resolve().parent / "layout_editor/server.py"),
                 f"--layout={layout_path}", f"--port={port}"],
                stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        except OSError as error:
            raise LayoutEditorError(f"Layout editor did not start on port {port}: {error}") from error
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            if process.poll() is not None:
                break
            answering = layout_editor_answers(port)
            if answering is True:
                return url
            if answering is False:
                break
            time.sleep(0.05)
        if process.poll() is None:
            process.terminate()
            try:
                process.wait(timeout=1)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()
        raise LayoutEditorError(f"Layout editor did not start on port {port}.")


class Source:
    def __init__(self, collect=status_board.collect, rows: int = 12, fresh: float = FRESH_SECONDS, live=None, quick: float = LIVE_SECONDS,
                 act=None, pictures=None, say=None, writer=status_store.append, prioritize=None, transcripts=None, health=None, run_folder=None,
                 layout_editor=None):
        self.collect, self.rows, self.fresh, self.live, self.quick = collect, rows, fresh, live, quick
        self.act, self.pictures, self.say, self.writer, self.prioritize, self.transcripts = act, pictures, say, writer, prioritize, transcripts
        self.run_folder = run_folder
        self.health = health
        self.layout_editor = layout_editor
        self.token = secrets.token_urlsafe(24) if act or say or prioritize else ""
        self.extra: list[dict] = []
        self.joined: tuple = ((), [], [])
        self.lock = threading.Lock()
        self.building = threading.Lock()
        self.rendering = threading.Lock()
        self.version = 0
        self.board: tuple[datetime.datetime, dict] | None = None
        self.lived: tuple[datetime.datetime, dict] | None = None
        self.made: dict[bool, tuple[datetime.datetime, str]] = {}

    def current(self, now: datetime.datetime, force: bool = False) -> dict:
        return self.versioned(now, force)[0]

    def refresh(self) -> None:
        with self.building:
            self.lived = None

    def versioned(self, now: datetime.datetime, force: bool = False) -> tuple[dict, int]:
        with self.building:
            if force or not self.board or (now - self.board[0]).total_seconds() >= self.fresh:
                self.board = (now, self.collect())
                self.forget()
                self.lived = None
            if not self.lived or (now - self.lived[0]).total_seconds() >= self.quick:
                data = self.live(self.board[1]) if self.live else self.board[1]
                if self.run_folder:
                    active = data.get("service", {}).get("coordinator", {})
                    data = {**data, "runs": status_runs.index(self.run_folder, data["events"], active)}
                    if self.run_folder.parent == status_workers.folder().parent:
                        try:
                            data["workers"] = status_workers.read()
                        except (ValueError, OSError):
                            data["notes"] = [*data.get("notes", []), "Worker ledger unavailable. Check the service."]
                self.lived = (now, data)
            with self.lock:
                return self.lived[1], self.version

    def ticket_report(self, ident: str) -> bytes | None:
        if not status_board.TICKET.fullmatch(ident):
            return None
        data = self.current(status_store.now())

        def read(row: dict) -> str:
            said = status_store.git(status_store.ROOT, "cat-file", "-p", row["record_blob"], timeout=10) if row.get("record_blob") else None
            return said.stdout if said and said.returncode == 0 else ""
        return ticket_page(data, ident, read)

    def older(self, query: str, show: int) -> str:
        now = status_store.now()
        board = self.shown(self.versioned(now)[0])
        return older(board["events"], now, query, show, status_board.tags_of(board["machines"]))

    def shown(self, board: dict) -> dict:
        events = board.get("events", [])
        with self.lock:
            if not self.extra:
                return board
            known = {same_event(event) for event in events}
            self.extra = [event for event in self.extra if same_event(event) not in known]
            mark = (id(events), len(events), tuple(id(event) for event in self.extra))
            if self.joined[0] != mark:
                self.joined = (mark, [*events, *self.extra], events)
            return {**board, "events": self.joined[1]}

    def for_you(self) -> str:
        now = status_store.now()
        last = self.lived
        return for_you_part(self.shown(last[1] if last else self.versioned(now)[0]), now, self.token)

    def run_report(self, ident: str) -> bytes | None:
        if not self.run_folder or not status_runs.RUN.fullmatch(ident):
            return None
        data = self.current(status_store.now())
        row = data["runs"].get(ident)
        return status_runs.report(self.run_folder, ident, row, data["events"]) if row else None

    def text(self, force: bool = False, paused: bool = False) -> str:
        now = status_store.now()
        board, version = self.versioned(now, force)
        with self.rendering:
            with self.lock:
                cached, made = self.made.get(paused), self.made
            if cached and (now - cached[0]).total_seconds() < self.quick:
                return cached[1]
            board = self.shown(board)
            text = page(board, now, self.rows, collected=self.board[0], paused=paused, token=self.token)
            with self.lock:
                if version == self.version:
                    made[paused] = (now, text)
            return text

    def write(self, kind: str, fields, **named) -> dict | None:
        event = self.writer(kind, fields, **named)
        if event:
            with self.lock:
                self.extra.append(event)
        return event

    def forget(self) -> None:
        with self.lock:
            self.made = {}
            self.version += 1

    def collected(self) -> dict:
        if not self.board:
            self.current(status_store.now())
        return self.board[1]

    def events(self) -> list[dict]:
        events = self.collected().get("events", [])
        with self.lock:
            return [*events, *self.extra]

    def workers(self, data: dict) -> tuple[int, str]:
        self.refresh()
        board = self.current(status_store.now())
        if "workers" not in board:
            return 403, "Use the local worker service"
        try:
            result = status_workers.control(data, board)
        except (OSError, ValueError):
            return 503, "Worker ledger unavailable"
        self.refresh()
        return result

    def start_layout_editor(self, data: dict | None = None) -> tuple[int, str]:
        try:
            return 200, (self.layout_editor or launch_layout_editor)()
        except LayoutEditorError as error:
            return 503, str(error)

    def work(self, data: dict) -> tuple[int, str]:
        return status_work.apply(self.current(status_store.now()), data, self.write)

    def alert(self, data: dict) -> tuple[int, str]:
        self.refresh()
        return status_board.respond_to_alert(self.current(status_store.now()), data, self.write)

    def unread(self) -> frozenset:
        now = status_store.now()
        return readable(self.shown(self.current(now))["events"], now)

    def records(self) -> list[dict]:
        return self.collected().get("records", [])

    def sessions(self) -> list[dict]:
        now = status_store.now()
        return status_board.sessions_of(self.current(now), now)

    def accepted(self) -> dict:
        return self.collected().get("accept", {})


def handler(source: Source) -> type:
    class Page(http.server.BaseHTTPRequestHandler):
        def reply(self, code: int, body: bytes, kind: str = "text/html; charset=utf-8", expired=False, kept=False) -> None:
            self.send_response(code)
            if expired:
                self.send_header("X-Board-Error", "expired-page")
            self.send_header("Content-Type", kind)
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "private, max-age=3600" if kept else "no-store")
            self.end_headers()
            self.wfile.write(body)

        def do_GET(self):
            path, _, query = self.path.partition("?")
            if path == "/layout-editor":
                self.send_error(405)
                return
            if path == "/usage" and source.token:
                if not host_allowed(self.headers.get("Host", ""), self.server.server_address[1]):
                    self.send_error(403)
                    return
                try:
                    day = datetime.date.fromisoformat(query.removeprefix("day=")) if query else datetime.date.today()
                except ValueError:
                    self.send_error(400)
                    return
                self.reply(200, status_usage.page(day, STYLE, nav({}, True, "usage")).encode())
                return
            if path == "/efficiency" and source.token:
                if not host_allowed(self.headers.get("Host", ""), self.server.server_address[1]):
                    self.send_error(403)
                    return
                text = agent_efficiency.summary(agent_efficiency.report())
                body = ('<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width">'
                        '<title>Agent efficiency · Indemma</title>'
                        '<style>body{font:1rem/1.6 system-ui;max-width:54rem;margin:2rem auto;padding:0 1rem}'
                        'pre{font:inherit;white-space:pre-wrap}</style>'
                        '<a href="/#topics">Topics and tickets</a><h1>Agent efficiency</h1>'
                        f'<pre>{e(text)}</pre>')
                self.reply(200, body.encode())
                return
            if (path == "/play" or path.startswith("/play/")) and source.token:
                if not host_allowed(self.headers.get("Host", ""), self.server.server_address[1]):
                    self.send_error(403)
                    return
                self.reply(*status_play.answer(status_play.place(), path, query))
                return
            if path == "/messages" and source.token:
                if not host_allowed(self.headers.get("Host", ""), self.server.server_address[1]):
                    self.send_error(403)
                    return
                asked = urllib.parse.parse_qs(query)
                show = asked.get("show", [str(OLDER_PAGE)])[0]
                if not re.fullmatch(r"[1-9][0-9]{0,4}", show):
                    self.send_error(400)
                    return
                self.reply(200, source.older(asked.get("q", [""])[0][:200], int(show)).encode())
                return
            if path == "/foryou" and source.token:
                if not host_allowed(self.headers.get("Host", ""), self.server.server_address[1]):
                    self.send_error(403)
                    return
                self.reply(200, source.for_you().encode(), "application/json")
                return
            if path == "/health" and source.health:
                self.reply(200, json.dumps(source.health()).encode(), "application/json")
                return
            if path.startswith("/pic/") and source.pictures:
                parts = path.split("/")
                name = status_accept.picture_name(source.records(), parts[2], parts[3]) if len(parts) in (4, 5) else None
                try:
                    found = source.pictures(name) if name else None
                except OSError:
                    found = None
                if found and len(parts) == 5 and status_reports.picture_digest(name, found[0]) != parts[4]:
                    found = None
                asked = urllib.parse.parse_qs(query, keep_blank_values=True)
                if found and "v" in asked and asked["v"][0] != status_accept.version(name):
                    found = None
                if not found:
                    self.send_error(404)
                    return
                if "thumb" in asked:
                    found = status_accept.thumbnail(found)
                self.reply(200, found[0], found[1], kept="v" in asked or len(parts) == 5)
                return
            if path.startswith("/ticket/"):
                if not host_allowed(self.headers.get("Host", ""), self.server.server_address[1]):
                    self.send_error(403)
                    return
                body = source.ticket_report(path[8:])
                if body is None:
                    self.send_error(404)
                else:
                    self.reply(200, body)
                return
            if path.startswith("/run/"):
                if not host_allowed(self.headers.get("Host", ""), self.server.server_address[1]):
                    self.send_error(403)
                    return
                body = source.run_report(path[5:])
                if body is None:
                    self.send_error(404)
                else:
                    self.reply(200, body)
                return
            if path.startswith("/session/") and source.transcripts:
                if not host_allowed(self.headers.get("Host", ""), self.server.server_address[1]):
                    self.send_error(403)
                    return
                self.reply(*source.transcripts(path, source.sessions(), source.token))
                return
            if path != "/":
                self.send_error(404)
                return
            flags = {flag.partition("=")[0] for flag in query.split("&")}
            self.reply(200, source.text(force="now" in flags, paused="pause" in flags).encode())

        def size(self) -> int | None:
            said = self.headers.get_all("Content-Length") or []
            if len(said) != 1 or not said[0].strip().isdigit():
                return None
            return int(said[0])

        def own(self, size: int | None) -> bool:
            origin, host, port = self.headers.get("Origin"), self.headers.get("Host", ""), self.server.server_address[1]
            site = self.headers.get("Sec-Fetch-Site")
            kind = self.headers.get("Content-Type", "").split(";")[0].strip().lower()
            return (host_allowed(host, port) and (not origin or origin == f"http://{host}") and site in (None, "same-origin")
                    and kind == "application/json" and size is not None and 0 < size <= MAX_BODY)

        def do_POST(self):
            done = {"/workers": source.say if source.run_folder else None, "/work": source.say, "/act": source.act, "/say": source.say, "/alert": source.say, "/priority": source.prioritize, "/layout-editor": source.start_layout_editor}.get(self.path)
            size = self.size()
            if not done or not source.token or not self.own(size):
                self.reply(403, b"Not saved. Open the board using its local address and port, then try again.", "text/plain")
                return
            try:
                data = json.loads(self.rfile.read(size))
            except ValueError:
                self.send_error(400)
                return
            if not isinstance(data, dict) or not isinstance(data.get("token"), str) or not data["token"].isascii() or not secrets.compare_digest(data["token"], source.token):
                self.reply(403, b"Not saved. The board restarted. Refresh the page and try again.", "text/plain", expired=True)
                return
            if self.path == "/workers":
                code, said = source.workers(data)
            elif self.path == "/work":
                code, said = source.work(data)
            elif self.path == "/alert":
                code, said = source.alert(data)
            elif self.path == "/act":
                code, said = source.act(data, source.accepted(), source.write)
            elif self.path == "/priority":
                code, said = source.prioritize(data, source.records(), source.events(), source.write)
            elif self.path == "/layout-editor":
                code, said = source.start_layout_editor(data)
            else:
                code, said = source.say(data, source.write, source.unread(), board=source.collected())
            if code == 200:
                source.forget()
            self.reply(code, said.encode(), "text/plain; charset=utf-8")

        def log_message(self, *args):
            pass

    return Page


def server(source: Source, bind: str = BIND, port: int = PORT) -> http.server.ThreadingHTTPServer:
    return http.server.ThreadingHTTPServer((bind, port), handler(source))
