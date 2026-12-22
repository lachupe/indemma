import functools
import json
import os
import re
import time
from pathlib import Path

import play_story
import status_store

place = functools.lru_cache(maxsize=1)(status_store.storage)
SESSION = re.compile(r"^[0-9]{8}-[0-9]{6}-[a-z0-9-]{1,60}$", re.I)
CHUNK = 1 << 20
SHOWN = 40
LIVE_S = 30


def folder(storage) -> Path:
    return Path(storage) / "play-server"


def sessions(storage, now=None) -> list[dict]:
    now = time.time() if now is None else now
    rows = []
    try:
        found = [entry for entry in os.scandir(folder(storage)) if SESSION.match(entry.name) and entry.is_dir(follow_symlinks=False)]
    except OSError:
        return []
    for entry in sorted(found, key=lambda one: one.name, reverse=True)[:SHOWN]:
        try:
            said = os.stat(Path(entry.path) / "wire.jsonl")
        except OSError:
            continue
        rows.append({"id": entry.name, "bytes": said.st_size, "age": max(0, int(now - said.st_mtime)), "live": now - said.st_mtime < LIVE_S})
    return rows


def lines(storage, session: str, since: int) -> dict | None:
    if not SESSION.match(session):
        return None
    path = folder(storage) / session / "wire.jsonl"
    try:
        size = path.stat().st_size
        if since < 0:
            since = max(0, size - CHUNK)
        with open(path, "rb") as handle:
            handle.seek(min(since, size))
            data = handle.read(CHUNK)
    except OSError:
        return None
    end = data.rfind(b"\n") + 1
    found = []
    for line in data[:end].split(b"\n"):
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        if isinstance(entry, dict):
            found.append({**entry, "story": play_story.told(entry)})
    if not end and len(data) == CHUNK:
        end = len(data)
    return {"lines": found, "next": min(since, size) + end, "more": min(since, size) + end < size and end > 0}


STYLE = """
:root{color-scheme:light dark;--line:#8883;--good:#1a8f5f;--bad:#cf3a2d;--sent:#b86e08;--note:#b0378f}
body{font:16px/1.5 system-ui;margin:0}header{position:sticky;top:0;background:Canvas;border-bottom:1px solid var(--line);padding:.6rem 1rem;z-index:1}
h1{font-size:1.1rem;margin:0 0 .3rem}header a,li a{color:LinkText}label{margin-right:1rem;white-space:nowrap}
#test{margin:.3rem 0;font-weight:600}main{max-width:62rem;padding:.6rem 1rem 3rem}
.row{display:grid;grid-template-columns:6.2rem 5.2rem minmax(0,1fr);gap:.6rem;padding:.12rem 0}
.row time,.who,.dim{color:GrayText;font-size:.88em}.row pre{margin:0;white-space:pre-wrap;overflow-wrap:anywhere;font:inherit}
.mume pre.story{font:14px/1.5 ui-monospace,monospace}.sent pre.story{color:var(--sent);font-weight:600}.game pre.story,.passed pre.story{color:var(--good)}
.passed pre.story,.test pre.story{font-weight:600}.failed pre.story,.blocked pre.story,.dropped pre.story{color:var(--bad);font-weight:600}
.session pre.story{color:GrayText}.note pre.story{color:var(--note)}.test{border-top:1px solid var(--line);margin-top:.5rem;padding-top:.5rem}
pre.raw{display:none}.everything pre.raw{display:block;font:12px/1.45 ui-monospace,monospace;color:GrayText}.quiet{display:none}.everything .quiet{display:grid}
.row[hidden]{display:none}@media(max-width:40rem){.row{grid-template-columns:4.6rem minmax(0,1fr)}.row time{display:none}}
"""

SCRIPT = """
const box=document.getElementById('lines'),test=document.getElementById('test'),state=document.getElementById('state'),find=document.getElementById('find');
let since=-1,stay=true,clock='';
function put(tag,cls,words){const one=document.createElement(tag);one.className=cls;one.textContent=words;return one}
function add(e){
 const s=e.story,raw={...e};for(const k of['story','t'])delete raw[k];
 const row=put('div','row '+(s?s.kind:'quiet'),''),now=new Date(e.t*1000).toLocaleTimeString();
 row.append(put('time','',s&&now===clock?'':now),put('span','who',s?s.label:e.from));if(s)clock=now;
 const cell=put('div','','');if(s)cell.append(put('pre','story',s.text));cell.append(put('pre','raw',JSON.stringify(raw)));row.append(cell);
 if(s&&['test','passed','failed'].includes(s.kind))test.textContent=s.label+': '+s.text;
 box.append(row);show(row);while(box.childElementCount>4000)box.firstChild.remove()}
function show(row){row.hidden=!!find.value&&!row.textContent.toLowerCase().includes(find.value.toLowerCase())}
find.addEventListener('input',()=>{for(const row of box.children)show(row)});
document.getElementById('all').addEventListener('change',e=>box.classList.toggle('everything',e.target.checked));
document.getElementById('stay').addEventListener('change',e=>{stay=e.target.checked});
async function turn(){let wait=700;
 try{const r=await fetch(location.pathname+'/lines?since='+since,{cache:'no-store'});
  if(!r.ok)throw 0;const d=await r.json();since=d.next;d.lines.forEach(add);state.textContent='';if(d.more)wait=0;
  if(d.lines.length&&stay)scrollTo(0,document.body.scrollHeight)}
 catch(e){state.textContent='The board does not answer.';wait=3000}
 setTimeout(turn,wait)}
turn();
"""


def top(title: str) -> str:
    return ('<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">'
            f"<title>{title}</title><style>{STYLE}</style></head><body>")


def index(storage, now=None) -> str:
    rows = sessions(storage, now)
    items = "".join('<li><a href="/play/%s">%s</a> <span class="dim">%s, %d KB</span></li>' % (
        r["id"], r["id"], "running" if r["live"] else "last line %d min ago" % (r["age"] // 60), r["bytes"] // 1024) for r in rows)
    return (top("Play tests · Indemma") + '<header><h1>Play tests</h1><a href="/">Status board</a></header><main>'
            + (f"<ul>{items}</ul>" if rows else "<p>No play test has run on this machine.</p>") + "</main></body></html>")


def page(storage, session: str) -> str | None:
    if not SESSION.match(session) or not (folder(storage) / session / "wire.jsonl").is_file():
        return None
    return (top(f"{session} · play test") + f'<header><h1>{session}</h1><a href="/play">All play tests</a><div id="test"></div>'
            '<div><label><input type="checkbox" id="stay" checked> Follow</label><label><input type="checkbox" id="all"> Everything, as recorded</label>'
            '<label>Find <input type="search" id="find"></label></div><div id="state" role="status"></div></header>'
            f'<main id="lines"></main><script>{SCRIPT}</script></body></html>')


def answer(storage, path: str, query: str) -> tuple[int, bytes, str]:
    parts = path.strip("/").split("/")
    if len(parts) == 1:
        return 200, index(storage).encode(), "text/html; charset=utf-8"
    if len(parts) == 3 and parts[2] == "lines":
        since = query.removeprefix("since=")
        found = lines(storage, parts[1], int(since)) if re.fullmatch(r"-?[0-9]{1,15}", since) else None
        return (200, json.dumps(found, ensure_ascii=False).encode(), "application/json") if found else (404, b"{}", "application/json")
    body = page(storage, parts[1]) if len(parts) == 2 else None
    return (200, body.encode(), "text/html; charset=utf-8") if body else (404, b"No such play test", "text/plain")
