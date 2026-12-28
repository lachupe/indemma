"""The acceptance view of the status page (FEAT.583): what waits on the user, with the pictures, and the user's clicks.

A ticket at stage `user` shows its title, the pictures kept with it (the player's request picture and the pictures a
verifier passed), its last hand-over note and the buttons Accept and Not yet (with a note). A question, or a ticket
blocked on a decision, shows its text, the recommended option and an input with the buttons You decide, Submit and
Do not understand, let's talk. A click is an event of the state store (`answered`, `delegated`, `talk`, `verdict`) that
the ticket's owner reads with `tools/status.py answers`. Accept and Not yet also write a results file for
`tools/accept.py apply` (the one path that changes a record, published on the records branch at once, ADR 0400); the page never edits a
record.
"""
import datetime
import hashlib
import html
import io
import re
import shlex
import subprocess
import threading
from pathlib import Path

import accept
import status_board
import status_messages
import status_store
import task_index

COORDINATOR = "coordinator"
UNASSIGNED = "unassigned"
MAX_TEXT = 4000
ACTIONS = ("accept", "notyet", "answer", "delegate", "talk")
PICTURE = re.compile(r"^finds/[A-Za-z0-9._-]+(/[A-Za-z0-9._-]+)*\.(webp|png|jpe?g)$")
TYPES = {".webp": "image/webp", ".png": "image/png", ".jpg": "image/jpeg", ".jpeg": "image/jpeg"}
RECOMMEND = re.compile(r"[^.?!\n]*\brecommend[^.?!\n]*[.?!]?", re.I)
REMOTE = "{ cd mume/indemma 2> /dev/null || cd mume/mume3d; } && cat ../keep/%s"
FETCH_SECONDS = 20
GOTO_SHOWN = 3
READ_SECONDS = 60


def read_all(root, ref: str, paths: list[str]) -> dict[str, str]:
    wanted = list(dict.fromkeys(p for p in paths if p))
    if not wanted:
        return {}
    try:
        done = subprocess.run(["git", "-C", str(root), "cat-file", "--batch"], input="".join(f"{ref}:{p}\n" for p in wanted).encode(),
                              capture_output=True, timeout=READ_SECONDS)
    except (subprocess.TimeoutExpired, OSError):
        return {}
    found, out, at = {}, done.stdout, 0
    for path in wanted:
        end = out.find(b"\n", at)
        if end < 0:
            break
        head = out[at:end].split()
        at = end + 1
        if len(head) == 3 and head[1] == b"blob":
            size = int(head[2])
            found[path] = out[at:at + size].decode("utf-8", "replace")
            at += size + 1
    return found


def recommended(text: str) -> str:
    found = RECOMMEND.search(text)
    return found.group(0).strip() if found else ""


def owner_of_record(record: dict) -> str:
    owner = record.get("owner")
    return owner if owner not in (None, "", UNASSIGNED) else COORDINATOR


def track_of_record(record: dict) -> str:
    return record.get("assigned_track") or task_index.assigned_track(record)


def collect(root, records: list[dict], ref: str = "origin/main") -> dict:
    found = status_board.waits_on_user(records)
    order = lambda r: (r.get("priority", "P9"), r["id"])
    texts = read_all(root, ref, [r.get("path", "") for r in found["to check"] + found["questions"]])
    tickets, questions = [], []
    for record in sorted(found["to check"], key=order):
        text = texts.get(record.get("path", ""), "")
        tickets.append({"id": record["id"], "title": record["title"], "priority": record.get("priority", ""), "owner": owner_of_record(record),
                        "track": track_of_record(record),
                        "request": str(accept.request_block(text).get("description", "")).strip(),
                        "handoff": str(record.get("stage_note", "")), "pictures": record.get("pictures", []),
                        "rooms": record.get("rooms", [])})
    for record in sorted(found["questions"], key=order):
        asked = accept.questions_of(texts.get(record.get("path", ""), ""))
        if asked.get("items"):
            questions.append({"id": record["id"], "title": record["title"], "priority": record.get("priority", ""),
                              "owner": owner_of_record(record), "intro": asked["intro"],
                              "track": track_of_record(record),
                              "rooms": record.get("rooms", []), "pictures": record.get("pictures", []),
                              "items": [{"id": f"{record['id']}?{n}", "text": q, "recommended": recommended(q)}
                                        for n, q in enumerate(asked["items"], 1)]})
    for record in sorted(found["to decide"], key=order):
        said = str(record.get("stage_note") or record["title"])
        questions.append({"id": record["id"], "title": record["title"], "priority": record.get("priority", ""),
                          "owner": owner_of_record(record), "intro": "",
                          "track": track_of_record(record),
                          "rooms": record.get("rooms", []), "pictures": record.get("pictures", []),
                          "items": [{"id": record["id"], "text": said, "recommended": recommended(said)}]})
    return {"tickets": tickets, "questions": questions}


def picture_name(records: list[dict], ident: str, number: str) -> str | None:
    for record in records:
        pictures = record.get("pictures") or []
        if record["id"] == ident and number.isdigit() and int(number) < len(pictures):
            name = pictures[int(number)]["name"]
            return name if PICTURE.match(name) and ".." not in name.split("/") else None
    return None


def picture_bytes(name: str, keep: Path, cache: Path, host: str = "", run=subprocess.run) -> tuple[bytes, str] | None:
    if not PICTURE.match(name) or ".." in name.split("/"):
        return None
    kind = TYPES[Path(name).suffix.lower()]
    for folder in (keep, cache):
        if (folder / name).is_file():
            return (folder / name).read_bytes(), kind
    if not host:
        return None
    try:
        done = run(["ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=8", host, REMOTE % shlex.quote(name)],
                   capture_output=True, timeout=FETCH_SECONDS)
    except (subprocess.TimeoutExpired, OSError):
        return None
    if done.returncode != 0 or not done.stdout:
        return None
    (cache / name).parent.mkdir(parents=True, exist_ok=True)
    (cache / name).write_bytes(done.stdout)
    return done.stdout, kind


def owner_of(accepted: dict, ident: str) -> str:
    base = ident.split("?", 1)[0]
    for one in [*accepted.get("tickets", []), *accepted.get("questions", [])]:
        if one["id"] == base:
            return one["owner"]
    return COORDINATOR


def known(accepted: dict, action: str, ticket: str, qid: str) -> bool:
    if action in ("accept", "notyet"):
        return any(t["id"] == ticket for t in accepted.get("tickets", []))
    return any(i["id"] == qid and q["id"] == ticket for q in accepted.get("questions", []) for i in q["items"])


def text_of(data: dict, key: str) -> str | None:
    value = data.get(key)
    return "" if value is None else value.strip() if isinstance(value, str) else None


def asked_text(accepted: dict, qid: str) -> str:
    return next((i["text"] for q in accepted.get("questions", []) for i in q["items"] if i["id"] == qid), "")


def act(data, accepted: dict, storage: Path, write=status_store.append, say=status_messages.post, now=None,
        results=accept.write_results) -> tuple[int, str]:
    if not isinstance(data, dict) or data.get("action") not in ACTIONS:
        return 400, "unknown action"
    action = data["action"]
    ticket, qid, text = (text_of(data, k) for k in ("ticket", "qid", "text"))
    if None in (ticket, qid, text):
        return 400, "a field is not text"
    if len(text) > MAX_TEXT:
        return 400, f"the text is over {MAX_TEXT} characters"
    if not known(accepted, action, ticket, qid):
        return 400, "unknown ticket or question"
    if action in ("answer", "notyet") and not text:
        return 400, "write something first"
    to = owner_of(accepted, ticket)
    user = status_messages.author(as_user=True)
    base = {**user, "ticket": ticket, "to": to, "id": status_messages.ident()}
    if action in ("accept", "notyet"):
        one = next(t for t in accepted["tickets"] if t["id"] == ticket)
        verdict = "done" if action == "accept" else "broken"
        path = results(storage, now or datetime.datetime.now(),
                       [{"id": ticket, "title": one["title"], "room": "", "room_name": "", "verdict": verdict, "comment": text}], [])
        if not write("verdict", {**base, "verdict": "accepted" if action == "accept" else "not yet", "text": text, "results": path.name}):
            path.unlink(missing_ok=True)
            return 500, "the event could not be written"
        return 200, "accepted" if action == "accept" else "not yet, sent back"
    asked = {"question": qid, "asked": asked_text(accepted, qid)}
    if action == "answer":
        return (200, "recorded") if write("answered", {**base, **asked, "text": text}) else (500, "the event could not be written")
    if action == "delegate":
        if not write("delegated", {**base, **asked, "text": text or "you decide"}):
            return 500, "the event could not be written"
        words = f"The user says YOU DECIDE on {qid}: decide it and record it as the coordinator's call."
        receivers = [COORDINATOR]
    else:
        if not write("talk", {**user, "ticket": ticket, **asked, "text": text or "do not understand"}):
            return 500, "the event could not be written"
        words = f"The user did not understand {qid} and wants to talk: explain it in plain words in the chat."
        receivers = list(dict.fromkeys((to, COORDINATOR)))
    words += f" The user wrote: {text}" if text else ""
    sent = [say(receiver, words, about=qid, as_user=True, write=write) for receiver in receivers]
    return (200, "recorded") if all(sent) else (500, "recorded, but a message could not be written")


def e(text) -> str:
    return html.escape(str(text))


def state(events: list[dict]) -> dict:
    found = {}
    for event in sorted(events, key=lambda one: one["at"]):
        if event["kind"] in ("answered", "delegated", "talk"):
            found[event.get("question", "")] = event
        elif event["kind"] == "verdict":
            found[event.get("ticket", "")] = event
        elif event["kind"] == "stage" and event.get("ticket"):
            found.pop(event["ticket"], None)
    return found


def answered(marks: dict, item: dict) -> dict | None:
    mark = marks.get(item["id"])
    return mark if mark and mark.get("asked", item["text"]) == item["text"] else None


def said(event: dict) -> str:
    labels = {"answered": "answered", "delegated": "left to you to decide", "talk": "asked to talk", "verdict": event.get("verdict", "")}
    return f'<div class="said">{e(labels[event["kind"]])} {e(status_store.moment(event["at"]).astimezone().strftime("%H:%M"))}' \
           f'{": " + e(event["text"]) if event.get("text") else ""}</div>'


def goto(rooms: list[str], shown: int = GOTO_SHOWN) -> str:
    if not rooms:
        return ""
    more = f' <span class="dim">+{len(rooms) - shown}</span>' if len(rooms) > shown else ""
    return ('<span class="gotos">' + "".join(
        f'<button type="button" class="goto" data-copy="#goto {e(room)}" title="copy #goto {e(room)}">#goto {e(room)}</button>'
        for room in rooms[:shown]) + more + "</span>")


def version(name: str) -> str:
    return hashlib.sha256(name.encode()).hexdigest()[:12]


def thumbs(ident: str, pictures: list[dict], small: bool = False) -> str:
    if not pictures:
        return ""
    return (f'<div class="thumbs{" small" if small else ""}">' + "".join(
        f'<figure><img class="thumb" loading="lazy" data-group="{e(ident)}" data-caption="{e(p["label"])}" alt="{e(p["label"])}" '
        f'src="/pic/{e(ident)}/{n}?thumb&amp;v={version(p["name"])}" data-full="/pic/{e(ident)}/{n}?v={version(p["name"])}">'
        f'{"" if small else caption(p["label"])}</figure>'
        for n, p in enumerate(pictures)) + "</div>")


THUMB_PIXELS = 480
THUMBS_KEPT = 400
_thumbs: dict[str, tuple[bytes, str]] = {}
_thumbs_lock = threading.Lock()


def thumbnail(found: tuple[bytes, str]) -> tuple[bytes, str]:
    data, kind = found
    digest = hashlib.sha256(data).hexdigest()
    with _thumbs_lock:
        if digest in _thumbs:
            return _thumbs[digest]
    try:
        from PIL import Image
        with Image.open(io.BytesIO(data)) as image:
            image.thumbnail((THUMB_PIXELS, THUMB_PIXELS))
            flat = Image.new("RGB", image.size, (255, 255, 255))
            shown = image.convert("RGBA")
            flat.paste(shown, mask=shown.getchannel("A"))
            out = io.BytesIO()
            flat.save(out, "JPEG", quality=82)
        made = (out.getvalue(), "image/jpeg")
    except Exception:
        made = found
    with _thumbs_lock:
        if len(_thumbs) >= THUMBS_KEPT:
            _thumbs.pop(next(iter(_thumbs)))
        _thumbs[digest] = made
    return made


def caption(label: str) -> str:
    return f'<figcaption class="dim">{e(label)}</figcaption>'


def plain_priority(one: dict) -> str:
    return f'<b>{e(one.get("priority", ""))}</b>'


def ticket_card(one: dict, marks: dict, live: bool, priority=plain_priority) -> str:
    track = f' · track {e(one["track"])}' if one.get("track") else ""
    out = [f'<div class="ask" data-ticket="{e(one["id"])}"><span class="chip">{e(one["id"])}</span> {priority(one)} {e(one["title"])} '
           f'<span class="dim">· owner {e(one["owner"])}{track}</span>']
    out += [f'<div class="dim">{e(one["request"])}</div>'] if one["request"] else []
    out += [f'<div class="dim">hand-over: {e(one["handoff"])}</div>'] if one["handoff"] else []
    out.append(goto(one.get("rooms", [])))
    out.append(thumbs(one["id"], one["pictures"]) or '<div class="dim">no picture on this machine for it</div>')
    if one["id"] in marks:
        out.append(said(marks[one["id"]]))
    elif live:
        out.append('<div class="row-act"><textarea rows="1" placeholder="note (needed for Not yet)"></textarea>'
                   '<button type="button" data-act="accept">Accept</button><button type="button" data-act="notyet">Not yet</button>'
                   '<span class="reply dim"></span></div>')
    return "".join(out) + "</div>"


def question_card(one: dict, marks: dict, live: bool, priority=plain_priority) -> str:
    track = f' · track {e(one["track"])}' if one.get("track") else ""
    out = [f'<div class="ask" data-ticket="{e(one["id"])}"><span class="chip">{e(one["id"])}</span> {priority(one)} {e(one["title"])} '
           f'<span class="dim">· owner {e(one["owner"])}{track}</span>']
    out += [" " + goto(one.get("rooms", [])), thumbs(one["id"], one.get("pictures", []))]
    out += [f'<div class="dim">{e(one["intro"])}</div>'] if one["intro"] else []
    for item in one["items"]:
        out.append(f'<div class="q" data-qid="{e(item["id"])}"><div>? {e(item["text"])}</div>')
        out += [f'<div class="rec"><b>recommended:</b> {e(item["recommended"])}</div>'] if item["recommended"] else []
        if mark := answered(marks, item):
            out.append(said(mark))
        elif live:
            out.append('<div class="row-act"><input type="text" maxlength="4000" placeholder="your answer">'
                       '<button type="button" data-act="delegate">You decide</button><button type="button" data-act="answer">Submit</button>'
                       '<button type="button" data-act="talk">Do not understand, let\'s talk</button><span class="reply dim"></span></div>')
        out.append("</div>")
    return "".join(out) + "</div>"


def pending(accepted: dict, events: list[dict]) -> dict:
    marks = state(events)
    tickets = [t for t in accepted["tickets"] if t["id"] not in marks]
    questions = [q for q in accepted["questions"] if not all(i["id"] in marks for i in q["items"])]
    return {"tickets": tickets, "questions": questions, "marks": marks,
            "decided": [t for t in accepted["tickets"] if t["id"] in marks],
            "answered": [q for q in accepted["questions"] if q not in questions]}


def view(accepted: dict, events: list[dict], live: bool, priority=plain_priority) -> str:
    left = pending(accepted, events)
    marks = left["marks"]
    out = [f'<details open id="accept-look"><summary><b>To look at and accept: {len(left["tickets"])}</b></summary>']
    out += [ticket_card(t, marks, live, priority) for t in left["tickets"]] or ['<div class="dim">nothing left to look at</div>']
    out.append("</details>")
    out.append(f'<details open id="accept-questions"><summary><b>Questions and decisions: {len(left["questions"])}</b></summary>')
    out += [question_card(q, marks, live, priority) for q in left["questions"]] or ['<div class="dim">no open question</div>']
    out.append("</details>")
    done = left["decided"] + left["answered"]
    if done:
        out.append(f'<details id="accept-decided"><summary><b>You decided: {len(done)}</b> <span class="dim">· they close at the next '
                   'landing</span></summary>')
        out += [ticket_card(t, marks, live, priority) for t in left["decided"]]
        out += [question_card(q, marks, live, priority) for q in left["answered"]]
        out.append("</details>")
    if not live:
        out.append('<p class="dim">The buttons work on the served page: tools/status.py open.</p>')
    return "".join(out)


STYLE = """
.thumbs { display: flex; flex-wrap: wrap; gap: 0.5rem; margin: 0.3rem 0; }
.thumbs.small img { height: 3rem; border-radius: 4px; }
.gotos { display: inline-flex; flex-wrap: wrap; gap: .25rem; vertical-align: baseline; }
button.goto { font: .75rem ui-monospace, monospace; font-weight: 500; padding: 0 .3rem; border-radius: 4px; }
button.goto.copied { color: var(--done); }
.thumbs figure { margin: 0; } .thumbs img { height: 7rem; border-radius: 6px; border: 1px solid var(--line); cursor: zoom-in; display: block; }
.ask { border-top: 1px solid var(--line); padding: 0.45rem 0; margin-left: 1rem; }
.q { margin: 0.3rem 0 0.3rem 0.5rem; } .rec { color: var(--done); font-size: 0.85rem; }
.row-act { display: flex; flex-wrap: wrap; gap: 0.4rem; align-items: center; margin: 0.3rem 0; }
.row-act input, .row-act textarea { flex: 1 1 14rem; font: inherit; padding: 0.2rem 0.4rem; border: 1px solid var(--line); border-radius: 6px; background: var(--surface); color: var(--ink); }
.said { color: var(--s1); font-size: 0.85rem; }
#lightbox { position: fixed; inset: 0; background: rgba(0,0,0,0.88); display: flex; align-items: center; justify-content: center; z-index: 10; }
#lightbox[hidden] { display: none; } #lightbox img { max-width: 92vw; max-height: 88vh; } #lightbox .cap { position: fixed; bottom: 1rem; color: #fff; }
#lightbox button { position: fixed; font-size: 2rem; background: rgba(255,255,255,0.15); color: #fff; border: none; }
#lightbox .prev { left: 1rem; } #lightbox .next { right: 1rem; } #lightbox .x { top: 1rem; right: 1rem; }
"""
SCRIPT = """
const box = document.createElement("div");
box.id = "lightbox"; box.hidden = true;
box.innerHTML = '<button class="x" type="button">×</button><button class="prev" type="button">‹</button><img alt=""><button class="next" type="button">›</button><div class="cap"></div>';
document.documentElement.append(box);
let group = [], at = 0;
const copied = async (chip) => {
  const text = chip.dataset.copy;
  try { await navigator.clipboard.writeText(text); }
  catch { const area = document.createElement("textarea"); area.value = text; document.body.append(area); area.select();
    document.execCommand("copy"); area.remove(); }
  chip.classList.add("copied"); setTimeout(() => chip.classList.remove("copied"), 1200);
};
const show = (i) => { at = (i + group.length) % group.length; box.querySelector("img").src = group[at].dataset.full || group[at].src;
  box.querySelector(".cap").textContent = (group[at].dataset.caption || "") + " " + (at + 1) + "/" + group.length; box.hidden = false; };
document.addEventListener("click", async (ev) => {
  const thumb = ev.target.closest("img.thumb");
  if (thumb) { ev.preventDefault();
    const same = [...document.querySelectorAll("img.thumb")].filter((t) => t.dataset.group === thumb.dataset.group);
    group = same.filter((t, i) => same.findIndex((o) => o.src === t.src) === i); show(group.findIndex((t) => t.src === thumb.src)); return; }
  const copy = ev.target.closest("[data-copy]");
  if (copy) { ev.preventDefault(); copied(copy); return; }
  if (box.contains(ev.target)) { const c = ev.target.className; if (c === "next") show(at + 1); else if (c === "prev") show(at - 1); else box.hidden = true; return; }
  const button = ev.target.closest("button[data-act]");
  if (!button) return;
  const ask = button.closest(".ask"), q = button.closest(".q"), field = button.parentElement.querySelector("input, textarea");
  const reply = button.parentElement.querySelector(".reply");
  button.disabled = true;
  const sent = await boardFetch("/act", { method: "POST", headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ token: token(), action: button.dataset.act,
      ticket: ask.dataset.ticket, qid: q ? q.dataset.qid : "", text: field ? field.value : "" }) })
    .finally(() => { button.disabled = false; });
  reply.textContent = await sent.text();
  if (sent.ok) { if (field) field.value = ""; refreshAfter(button); }
});
document.addEventListener("keydown", (ev) => { if (box.hidden) return;
  if (ev.key === "ArrowRight") show(at + 1); else if (ev.key === "ArrowLeft") show(at - 1); else if (ev.key === "Escape") box.hidden = true; });
window.typing = () => !box.hidden || [...document.querySelectorAll(".row-act input, .row-act textarea")].some((i) => i.value);
"""
