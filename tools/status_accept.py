"""The acceptance view of the status page (FEAT.583): what waits on the user, with the pictures, and the user's clicks.

A ticket at stage `user` shows its title, the pictures kept with it (the player's request picture and the pictures a
verifier passed), its last hand-over note and the buttons Accept and Not yet (with a note). A question, or a ticket
blocked on a decision, shows its text, the recommended option and an input with the buttons You decide, Submit and
Do not understand, let's talk. A click is an event of the state store (`answered`, `delegated`, `talk`, `verdict`) that
the ticket's owner reads with `tools/status.py answers`. Accept and Not yet also write a results file for
`tools/accept.py apply` (the one path that changes a record, on a branch the coordinator lands); the page never edits a
record.
"""
import datetime
import html
import json
import re
import secrets
import subprocess
from pathlib import Path

import accept
import finds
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
REMOTE = '{ cd mume/indemma 2> /dev/null || cd mume/mume3d; } && cat "../keep/$1"'
FETCH_SECONDS = 20


def read(root, ref: str, path: str) -> str:
    return status_store.git(root, "show", f"{ref}:{path}").stdout


def recommended(text: str) -> str:
    found = RECOMMEND.search(text)
    return found.group(0).strip() if found else ""


def collect(root, records: list[dict], ref: str = "origin/main") -> dict:
    tickets, questions = [], []
    for record in sorted(records, key=lambda r: (r.get("priority", "P9"), r["id"])):
        if record["status"] in task_index.FINAL:
            continue
        text = read(root, ref, record["path"]) if record.get("path") else ""
        owner = record.get("owner") if record.get("owner") not in (None, "", UNASSIGNED) else COORDINATOR
        if record.get("stage") == "user":
            names = finds.kept_names(text)
            pictures = ([{"name": names["request"], "label": "the player's request"}] if names["request"] else [])
            pictures += [{"name": name, "label": "after the fix"} for name in names["after"]]
            tickets.append({"id": record["id"], "title": record["title"], "priority": record.get("priority", ""), "owner": owner,
                            "request": str(accept.request_block(text).get("description", "")).strip(),
                            "handoff": str(record.get("stage_note", "")), "pictures": pictures})
        asked = accept.questions_of(text) if record.get("questions") else {}
        if asked.get("items"):
            questions.append({"id": record["id"], "title": record["title"], "owner": owner, "intro": asked["intro"],
                              "items": [{"id": f"{record['id']}?{n}", "text": q, "recommended": recommended(q)}
                                        for n, q in enumerate(asked["items"], 1)]})
        elif record["status"] in ("needs-decision", "blocked") and record.get("stage") != "user":
            said = str(record.get("blocked_on") or record.get("stage_note") or record["title"])
            questions.append({"id": record["id"], "title": record["title"], "owner": owner, "intro": "",
                              "items": [{"id": record["id"], "text": said, "recommended": recommended(said)}]})
    return {"tickets": tickets, "questions": questions}


def picture_name(accepted: dict, ident: str, number: str) -> str | None:
    for ticket in accepted.get("tickets", []):
        if ticket["id"] == ident and number.isdigit() and int(number) < len(ticket["pictures"]):
            name = ticket["pictures"][int(number)]["name"]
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
    done = run(["ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=8", host, "bash", "-c", REMOTE, "_", name],
               capture_output=True, timeout=FETCH_SECONDS)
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


def results_file(storage: Path, accepted: dict, ticket: str, verdict: str, text: str, now: datetime.datetime) -> Path:
    one = next(t for t in accepted["tickets"] if t["id"] == ticket)
    path = accept.results_path(storage, now)
    path.write_text(json.dumps({"schema": 1, "by": "user", "created_at": now.isoformat(timespec="seconds"), "answers": [],
                                "results": [{"id": ticket, "title": one["title"], "room": "", "room_name": "", "verdict": verdict, "comment": text}]},
                               indent=2, ensure_ascii=False) + "\n")
    return path


def act(data, accepted: dict, storage: Path, write=status_store.append, say=status_messages.post, now=None) -> tuple[int, str]:
    if not isinstance(data, dict) or data.get("action") not in ACTIONS:
        return 400, "unknown action"
    action = data["action"]
    ticket, qid, text = (str(data.get(k) or "").strip() for k in ("ticket", "qid", "text"))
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
        verdict = "done" if action == "accept" else "broken"
        stamp = now or datetime.datetime.now()
        path = results_file(storage, accepted, ticket, verdict, text, stamp)
        if not write("verdict", {**base, "verdict": "accepted" if action == "accept" else "not yet", "text": text, "results": path.name}):
            return 500, "the event could not be written"
        return 200, "accepted" if action == "accept" else "not yet, sent back"
    if action == "answer":
        done = write("answered", {**base, "question": qid, "text": text})
    elif action == "delegate":
        done = write("delegated", {**base, "question": qid, "text": text or "you decide"})
        if done:
            say(COORDINATOR, f"The user says YOU DECIDE on {qid}: decide it and record it as the coordinator's call.", about=qid, as_user=True)
    else:
        done = write("talk", {**user, "ticket": ticket, "question": qid, "text": text or "do not understand"})
        if done:
            words = f"The user did not understand {qid} and wants to talk: explain it in plain words in the chat."
            for receiver in dict.fromkeys((to, COORDINATOR)):
                say(receiver, words, about=qid, as_user=True)
    return (200, "recorded") if done else (500, "the event could not be written")


def e(text) -> str:
    return html.escape(str(text))


def state(events: list[dict]) -> dict:
    found = {}
    for event in events:
        if event["kind"] in ("answered", "delegated", "talk"):
            found[event.get("question", "")] = event
        elif event["kind"] == "verdict":
            found[event.get("ticket", "")] = event
    return found


def said(event: dict) -> str:
    labels = {"answered": "answered", "delegated": "left to you to decide", "talk": "asked to talk", "verdict": event.get("verdict", "")}
    return f'<div class="said">{e(labels[event["kind"]])} {e(status_store.moment(event["at"]).astimezone().strftime("%H:%M"))}' \
           f'{": " + e(event["text"]) if event.get("text") else ""}</div>'


def ticket_card(one: dict, marks: dict, live: bool) -> str:
    out = [f'<div class="ask" data-ticket="{e(one["id"])}"><span class="chip">{e(one["id"])}</span> <b>{e(one["priority"])}</b> {e(one["title"])} '
           f'<span class="dim">· owner {e(one["owner"])}</span>']
    out += [f'<div class="dim">{e(one["request"])}</div>'] if one["request"] else []
    out += [f'<div class="dim">hand-over: {e(one["handoff"])}</div>'] if one["handoff"] else []
    if one["pictures"]:
        out.append('<div class="thumbs">' + "".join(
            f'<figure><img class="thumb" loading="lazy" data-group="{e(one["id"])}" data-caption="{e(p["label"])}" alt="{e(p["label"])}" '
            f'src="/pic/{e(one["id"])}/{n}"><figcaption class="dim">{e(p["label"])}</figcaption></figure>'
            for n, p in enumerate(one["pictures"])) + "</div>")
    else:
        out.append('<div class="dim">no picture on this machine for it</div>')
    if one["id"] in marks:
        out.append(said(marks[one["id"]]))
    elif live:
        out.append('<div class="row-act"><textarea rows="1" placeholder="note (needed for Not yet)"></textarea>'
                   '<button type="button" data-act="accept">Accept</button><button type="button" data-act="notyet">Not yet</button>'
                   '<span class="reply dim"></span></div>')
    return "".join(out) + "</div>"


def question_card(one: dict, marks: dict, live: bool) -> str:
    out = [f'<div class="ask" data-ticket="{e(one["id"])}"><span class="chip">{e(one["id"])}</span> {e(one["title"])} '
           f'<span class="dim">· owner {e(one["owner"])}</span>']
    out += [f'<div class="dim">{e(one["intro"])}</div>'] if one["intro"] else []
    for item in one["items"]:
        out.append(f'<div class="q" data-qid="{e(item["id"])}"><div>? {e(item["text"])}</div>')
        out += [f'<div class="rec"><b>recommended:</b> {e(item["recommended"])}</div>'] if item["recommended"] else []
        if item["id"] in marks:
            out.append(said(marks[item["id"]]))
        elif live:
            out.append('<div class="row-act"><input type="text" maxlength="4000" placeholder="your answer">'
                       '<button type="button" data-act="delegate">You decide</button><button type="button" data-act="answer">Submit</button>'
                       '<button type="button" data-act="talk">Do not understand, let\'s talk</button><span class="reply dim"></span></div>')
        out.append("</div>")
    return "".join(out) + "</div>"


def view(accepted: dict, events: list[dict], live: bool) -> str:
    marks = state(events)
    out = [f'<details open><summary><b>To look at and accept: {len(accepted["tickets"])}</b></summary>']
    out += [ticket_card(t, marks, live) for t in accepted["tickets"]] or ['<div class="dim">nothing at stage user</div>']
    out.append("</details>")
    out.append(f'<details open><summary><b>Questions and decisions: {len(accepted["questions"])}</b></summary>')
    out += [question_card(q, marks, live) for q in accepted["questions"]] or ['<div class="dim">no open question</div>']
    out.append("</details>")
    if not live:
        out.append('<p class="dim">The buttons work on the served page: tools/status.py open.</p>')
    return "".join(out)


STYLE = """
.thumbs { display: flex; flex-wrap: wrap; gap: 0.5rem; margin: 0.3rem 0; }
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
const show = (i) => { at = (i + group.length) % group.length; box.querySelector("img").src = group[at].src;
  box.querySelector(".cap").textContent = (group[at].dataset.caption || "") + " " + (at + 1) + "/" + group.length; box.hidden = false; };
document.addEventListener("click", async (ev) => {
  const thumb = ev.target.closest("img.thumb");
  if (thumb) { group = [...document.querySelectorAll("img.thumb")].filter((t) => t.dataset.group === thumb.dataset.group); show(group.indexOf(thumb)); return; }
  if (box.contains(ev.target)) { const c = ev.target.className; if (c === "next") show(at + 1); else if (c === "prev") show(at - 1); else box.hidden = true; return; }
  const button = ev.target.closest("button[data-act]");
  if (!button) return;
  const ask = button.closest(".ask"), q = button.closest(".q"), field = button.parentElement.querySelector("input, textarea");
  const reply = button.parentElement.querySelector(".reply");
  const sent = await fetch("/act", { method: "POST", headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ token: token(), action: button.dataset.act,
      ticket: ask.dataset.ticket, qid: q ? q.dataset.qid : "", text: field ? field.value : "" }) });
  reply.textContent = await sent.text();
  if (sent.ok) { if (field) field.value = ""; again(false); }
});
document.addEventListener("keydown", (ev) => { if (box.hidden) return;
  if (ev.key === "ArrowRight") show(at + 1); else if (ev.key === "ArrowLeft") show(at - 1); else if (ev.key === "Escape") box.hidden = true; });
window.typing = () => !box.hidden || [...document.querySelectorAll(".row-act input, .row-act textarea")].some((i) => i.value);
"""
