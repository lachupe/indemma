import functools
import json
import os
import re
import time
from pathlib import Path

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
            found.append(entry)
    return {"lines": found, "next": min(since, size) + end, "more": min(since, size) + end < size and end > 0}


STYLE = """
:root{color-scheme:light dark;--line:#8884;--mume:#2b7de0;--core:#8a5cd6;--engine:#1f9d6b;--client:#c77d14;--guard:#d0392b;--test:#555;--note:#b0378f}
body{font:15px/1.45 system-ui;margin:0}header{position:sticky;top:0;background:Canvas;border-bottom:1px solid var(--line);padding:.6rem 1rem;z-index:1}
h1{font-size:1.1rem;margin:0 0 .4rem}header a,li a{color:LinkText}label{margin-right:.8rem;white-space:nowrap}
#test{margin:.4rem 0;font-weight:600}main{padding:.4rem 1rem 3rem}
.row{display:grid;grid-template-columns:5.5rem 5rem minmax(0,1fr);gap:.6rem;border-bottom:1px solid var(--line);padding:.25rem 0}
.row time,.dim{color:GrayText;font-size:.85em}.who{font-weight:600}
.row pre{margin:0;white-space:pre-wrap;overflow-wrap:anywhere;font:13px/1.45 ui-monospace,monospace}
.mume .who{color:var(--mume)}.core .who{color:var(--core)}.engine .who{color:var(--engine)}.client .who,.server .who{color:var(--client)}
.guard .who{color:var(--guard)}.test .who{color:var(--test)}.note .who,.reaction .who{color:var(--note)}
.changed{color:var(--engine)}.failed pre{color:var(--guard);font-weight:600}
@media(max-width:40rem){.row{grid-template-columns:4.5rem minmax(0,1fr)}.row time{display:none}}
"""

SCRIPT = """
const box=document.getElementById('lines'),test=document.getElementById('test'),state=document.getElementById('state'),find=document.getElementById('find');
const off=new Set();let since=-1,stay=true;
function words(e){
 if(e.test)return e.test;
 if(e.note)return e.note;
 if(e.package!==undefined){let s=(e.package||(e.changed?'the client itself':'dropped'))+(e.payload?' '+e.payload:'');
  if(e.kept===false)s+='\\n  dropped: '+(e.why||'');if(e.by_hand)s+='\\n  given by hand';return s}
 if(e.changed)return 'by itself';
 if(e.refused)return 'refused '+e.refused+': '+(e.why||'');
 if(e.gmcp)return e.gmcp+' '+(e.payload||'');
 if(e.text!==undefined)return e.text.replace(/\\r/g,'');
 const rest={...e};for(const k of['n','t','from'])delete rest[k];
 return JSON.stringify(rest)}
function add(e){
 const row=document.createElement('div');row.className='row '+String(e.from).replace(/[^a-z]/g,'');
 const at=document.createElement('time');at.textContent=new Date(e.t*1000).toLocaleTimeString();
 const who=document.createElement('span');who.className='who';who.textContent=e.from;
 if(e.wire){who.title='made from line '+e.wire}
 const pre=document.createElement('pre');pre.textContent=words(e);
 if(e.changed)for(const [path,pair] of Object.entries(e.changed)){const c=document.createElement('div');c.className='changed';
  c.textContent='  '+path+': '+JSON.stringify(pair[0])+' → '+JSON.stringify(pair[1]);pre.append(c)}
 if(e.test){test.textContent=e.test;if(e.test.startsWith('failed'))row.classList.add('failed')}
 row.append(at,who,pre);box.append(row);show(row);while(box.childElementCount>3000)box.firstChild.remove()}
function show(row){const kind=row.classList[1];row.hidden=off.has(kind)||(find.value&&!row.textContent.toLowerCase().includes(find.value.toLowerCase()))}
function all(){for(const row of box.children)show(row)}
document.querySelectorAll('[data-kind]').forEach(c=>c.addEventListener('change',()=>{c.checked?off.delete(c.dataset.kind):off.add(c.dataset.kind);all()}));
find.addEventListener('input',all);document.getElementById('stay').addEventListener('change',e=>{stay=e.target.checked});
async function turn(){let wait=700;
 try{const r=await fetch(location.pathname+'/lines?since='+since,{cache:'no-store'});
  if(!r.ok)throw 0;const d=await r.json();since=d.next;d.lines.forEach(add);state.textContent='';if(d.more)wait=0;
  if(d.lines.length&&stay)scrollTo(0,document.body.scrollHeight)}
 catch(e){state.textContent='The board does not answer.';wait=3000}
 setTimeout(turn,wait)}
turn();
"""
KINDS = (("mume", "MUME"), ("core", "Core packages"), ("engine", "Engine by itself"), ("client", "Client"), ("server", "Test server"),
         ("guard", "Guard"), ("test", "Test"), ("note", "Notes"))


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
    kinds = "".join(f'<label><input type="checkbox" data-kind="{kind}" checked> {label}</label>' for kind, label in KINDS)
    return (top(f"{session} · play test") + f'<header><h1>{session}</h1><a href="/play">All play tests</a><div id="test"></div>'
            f'<div>{kinds}<label><input type="checkbox" id="stay" checked> Follow</label>'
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
