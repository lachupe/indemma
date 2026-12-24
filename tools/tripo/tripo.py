#!/usr/bin/env python3
"""Tripo3D's REST API for Indemma models, beside tools/meshy/meshy.py: each step sends one task, waits, downloads,
and keeps a record. The how-to, the prices and the comparison with Meshy are docs/current/assets-and-models.md, "Tripo"; read it before spending.

    tools/tripo/tripo.py balance                                              free
    tools/tripo/tripo.py image   JOB --prompt "..." [--ref FILE ...] [--ref-id ID] [--image-id ID]   a picture, 5 or 10 credits
    tools/tripo/tripo.py views   JOB [--image FILE | --from-id ID]          front, left, back and right of a picture, 10 credits
    tools/tripo/tripo.py image3d JOB (--image FILE | --from-meshy MESHYJOB) [--faces 3000] [--version ...]
    tools/tripo/tripo.py text3d  JOB --prompt "..." [--negative "..."] [--faces 3000]
    tools/tripo/tripo.py multi3d JOB --front F [--left L] [--back B] [--right R] [--faces 3000]
    tools/tripo/tripo.py texture JOB [--from STEP]          re-texture the job's model (better texture)
    tools/tripo/tripo.py import  JOB --model FILE.glb       a model of our own (a Meshy body), for rigcheck and rig
    tools/tripo/tripo.py rigcheck JOB [--from STEP]          free: can it be rigged, and as what
    tools/tripo/tripo.py rig     JOB [--type quadruped] [--spec tripo|mixamo|unreal|...]   biped and beasts alike
    tools/tripo/tripo.py animate JOB --anim preset:quadruped:walk [--anim ...]   the job's rig
    tools/tripo/tripo.py task    TASK_ID                     free: a task's state, as Tripo returns it

Every paid step asks nothing: the caller confirms the cost first (docs/current/assets-and-models.md, "Tripo"). Add --dry to any
step to print the request instead of sending it.

JOB is a folder under the storage root (TRIPO_STORE, default <store>/tripo, the store checkout when there is one, else storage/tripo beside the main checkout:
tools/store_paths.py), outside git: JOB/image.png, JOB/model.glb, JOB/rigged.glb, JOB/anim-<name>.glb and JOB/tasks.jsonl, one line per task with what was sent and what
came back (credits included). A step that needs an earlier one reads its task id from there.

The picture library (tools/images/img.py, docs/current/assets-and-models.md, "The picture library"): image3d takes a library picture by --image-id and every 3D
step notes on the picture's record what was made from it (a file is matched by its bytes, filed under unsorted/ if
new); the picture Tripo draws for itself in a text3d step is filed as unsorted/tripo-JOB.

The key is TRIPO_API_KEY, or else the file ~/.config/tripo/api_key (mode 600); it is never printed.
"""

import argparse
import json
import mimetypes
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid

# The international platform's v3 API, one endpoint per operation, which platform.tripo3d.ai's keys open
# (openapi.tripo3d.com is China's and refuses them). v2 is shut down (2026-10-27); task ids carried over unchanged.
# The guide is developers.tripo3d.ai/en/docs/migration-v2-to-v3.
BASE = "https://openapi.tripo3d.ai/v3"
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))  # the project, for the package bake
import asset_jobs  # noqa: E402
import look_rule  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

STORE = store_paths.store("tripo")
MESHY_STORE = store_paths.store("meshy")
KEY_FILE = os.path.expanduser("~/.config/tripo/api_key")
DONE = ("success", "failed", "cancelled", "banned", "expired", "unknown")


def key():
    found = os.environ.get("TRIPO_API_KEY", "")
    if not found and os.path.exists(KEY_FILE):
        found = open(KEY_FILE).read().strip()
    if not found.startswith("tsk_"):
        sys.exit("tripo.py: no TRIPO_API_KEY in the environment and no key in %s" % KEY_FILE)
    return found


def call(method, path, body=None, data=None, content_type="application/json"):
    look_rule.check_body(body, "tripo.py " + path)
    if body is not None:
        data = json.dumps(body).encode()
    request = urllib.request.Request(BASE + path, method=method, data=data,
                                     headers={"Authorization": "Bearer " + key(), "Content-Type": content_type})
    for attempt in range(6):
        try:
            with urllib.request.urlopen(request, timeout=180) as reply:
                answer = json.loads(reply.read())
            break
        except urllib.error.HTTPError as error:
            # A gateway's passing failure while a task is polled (a 502 left Mithnaur's paid rig undownloaded,
            # 2026-10-06): wait and ask again. A POST is repeated only after a 429, which made no task: nothing is paid twice.
            if method == "GET" and error.code in (429, 500, 502, 503, 504) and attempt < 5:
                time.sleep(5 * (attempt + 1))
                continue
            if error.code == 429 and attempt < 5:
                print("tripo.py: another task is running on the account, waiting", file=sys.stderr)
                time.sleep(20 * (attempt + 1))
                continue
            sys.exit("tripo.py: HTTP %d on %s: %s" % (error.code, path, error.read().decode()[:400]))
        except urllib.error.URLError as error:
            if method == "GET" and attempt < 5:
                time.sleep(5 * (attempt + 1))
                continue
            sys.exit("tripo.py: %s on %s" % (error.reason, path))
    if answer.get("code") != 0:
        sys.exit("tripo.py: %s answered %s" % (path, json.dumps(answer)[:400]))
    return answer["data"]


def job_dir(job):
    return asset_jobs.job_dir(STORE, job)


def log(job, entry):
    asset_jobs.log(STORE, job, entry)


def last_task(job, steps):
    """The newest successful task of any of these steps in the job's record."""
    return asset_jobs.last_task(STORE, job, steps, "success", "tripo.py")


def upload(file):
    """Sends a local picture or model (up to 60 MB); returns the file token a task takes as its input."""
    boundary = uuid.uuid4().hex
    kind = mimetypes.guess_type(file)[0] or "application/octet-stream"
    head = ('--%s\r\nContent-Disposition: form-data; name="file"; filename="%s"\r\nContent-Type: %s\r\n\r\n'
            % (boundary, os.path.basename(file), kind)).encode()
    data = head + open(file, "rb").read() + ("\r\n--%s--\r\n" % boundary).encode()
    return call("POST", "/files", data=data, content_type="multipart/form-data; boundary=" + boundary)["file_token"]


def upload_model(file):
    """Sends a model of our own by a presigned PUT, the way for files of any size up to 150 MB; returns its token."""
    signed = call("POST", "/files/presign", {"format": os.path.splitext(file)[1].lower().lstrip(".")})
    request = urllib.request.Request(signed["presigned_url"], method="PUT", data=open(file, "rb").read(),
                                     headers={"Content-Type": "application/octet-stream"})
    try:
        urllib.request.urlopen(request, timeout=300).read()
    except urllib.error.HTTPError as error:
        sys.exit("tripo.py: the model upload failed, HTTP %d: %s" % (error.code, error.read().decode()[:400]))
    return signed["file_token"]


def run(job, step, endpoint, body, shown=None, dry=False):
    """Sends one task to its endpoint, waits for it, logs it; returns the finished task."""
    if dry:
        print("POST " + endpoint)
        print(json.dumps(shown if shown is not None else body, indent=2, ensure_ascii=False))
        sys.exit(0)
    balance = lambda: call("GET", "/account/balance")  # noqa: E731
    before = balance().get("balance")
    task_id = call("POST", endpoint, body)["task_id"]
    print("%s %s: task %s sent" % (job, step, task_id), file=sys.stderr)
    while True:
        task = call("GET", "/tasks/" + task_id)
        if task.get("status") in DONE:
            break
        print("  %s %s%%" % (task.get("status"), task.get("progress", 0)), file=sys.stderr)
        time.sleep(10)
    after = balance().get("balance")
    entry = {"step": step, "id": task_id, "status": task.get("status"), "at": time.strftime("%Y-%m-%d %H:%M"),
             "sent": shown if shown is not None else body, "balance_before": before, "balance_after": after,
             # The task's own figure: the balance moves with every other task running at the time.
             "credits": task.get("credits_consumed"),
             "output": {k: v for k, v in (task.get("output") or {}).items() if "http" not in str(v)}}
    log(job, entry)
    print("%s %s: %s, %s credits (balance %s)" % (job, step, task.get("status"), entry["credits"], after),
          file=sys.stderr)
    if task.get("status") != "success":
        sys.exit("tripo.py: %s %s ended %s %s" % (job, step, task.get("status"), task.get("error_message", "")))
    return task


def download(task, out, keys=("pbr_model_url", "model_url", "base_model_url")):
    output = task.get("output") or {}
    for name in keys:
        if output.get(name):
            urllib.request.urlretrieve(output[name], out)
            print("%s (%d bytes, from %s)" % (out, os.path.getsize(out), name))
            return out
    sys.exit("tripo.py: task %s has no model in its output: %s" % (task.get("task_id"), list(output)))


# Credits for a picture by quality at up to 1K, up to 2K and 4K (developers.tripo3d.ai/en/pricing, read 2026-12-24).
SEEDREAM = ("seedream_v5", "seedream_v4")
GPT = ("chat_image_2.5_sunburst", "chat_image_2.5_flare", "chat_image_2")
PICTURE_PRICES = {"low": (10, 10, 15), "medium": (10, 10, 15), "high": (20, 25, 40), "xhigh": (25, 30, 45), "max": (30, 50, 50)}
VIEWS_PRICE = 10
SIDES = ("front", "left", "back", "right")


def picture_price(model, size, quality):
    if model in SEEDREAM:
        return 5
    width, height = (int(n) for n in size.lower().split("x"))
    return PICTURE_PRICES[quality][0 if width * height <= 1024 * 1024 else 1 if width * height <= 2048 * 2048 else 2]


def picture_body(args, prompt):
    body = {"prompt": prompt, "model": args.model, "size": args.size, "output_format": "png"}
    if args.model in GPT:
        body["quality"] = args.quality
    if args.transparent:
        if not args.model.startswith("chat_image_2.5"):
            sys.exit("tripo.py: --transparent wants a chat_image_2.5 model")
        body["background"] = "transparent"
    return body


def make_picture(args):
    """One picture from words, or from words and reference pictures; filed in the picture library."""
    prompt = args.prompt
    if args.prompt_file:
        with open(args.prompt_file) as words:
            prompt = words.read().strip()
    if not prompt:
        sys.exit("tripo.py: image wants --prompt or --prompt-file")
    price = picture_price(args.model, args.size, args.quality)
    if price > 10 and not args.dear:
        sys.exit("tripo.py: this picture costs %d credits; --dear says the user agreed to more than 10" % price)
    body = picture_body(args, prompt)
    refs = list(args.ref) + [library().picture(name) for name in args.ref_id]
    for file in refs:
        if not os.path.exists(file):
            sys.exit("tripo.py: no reference picture %s" % file)
    if len(refs) > (4 if args.model in SEEDREAM else 16):
        sys.exit("tripo.py: %s takes fewer reference pictures" % args.model)
    path = "/generation/image-to-image" if refs else "/generation/text-to-image"
    shown = dict(body, **({"inputs": [os.path.abspath(f) for f in refs]} if refs else {}))
    print("%s image: %d credits" % (args.job, price), file=sys.stderr)
    if not args.dry and len(refs) == 1:
        body["input"] = upload(refs[0])
    elif not args.dry and refs:
        body["inputs"] = [upload(f) for f in refs]
    task = run(args.job, "image", path, body, shown, dry=args.dry)
    out = free_file(args.job, "picture")
    download(task, out, ("generated_image_url",))
    filed = library().add(args.image_id or "unsorted/tripo-" + args.job, out, provider="tripo", model=args.model,
                          how="edit" if refs else "text", prompt=prompt, task=task.get("task_id"),
                          settings={k: v for k, v in body.items() if k in ("size", "quality", "background")},
                          credits=task.get("credits_consumed"), **{"from": args.ref_id})
    library().index(quiet=True)
    return filed


def make_views(args):
    """The front, left, back and right of one picture; each filed beside it in the picture library."""
    file = library().picture(args.from_id) if args.from_id else args.image
    if not file or not os.path.exists(file):
        sys.exit("tripo.py: views wants --image FILE or --from-id ID")
    shown = {"input": os.path.abspath(file)}
    print("%s views: %d credits" % (args.job, VIEWS_PRICE), file=sys.stderr)
    body = shown if args.dry else {"input": upload(file)}
    task = run(args.job, "views", "/generation/image-to-multiview", body, shown, dry=args.dry)
    made = (task.get("output") or {}).get("generate_multiview_image") or {}
    base = args.image_id or args.from_id or "unsorted/tripo-" + args.job
    for n, side in enumerate(side for side in SIDES if made.get(side + "_view_url")):
        out = free_file(args.job, side)
        urllib.request.urlretrieve(made[side + "_view_url"], out)
        library().add("%s-%s" % (base, side), out, provider="tripo", model="image-to-multiview", how="multi-view",
                      task=task.get("task_id"), credits=task.get("credits_consumed") if n == 0 else 0,
                      **{"from": [args.from_id] if args.from_id else []})
    if not made:
        sys.exit("tripo.py: task %s has no views in its output" % task.get("task_id"))
    library().index(quiet=True)


def free_file(job, name):
    """JOB/name.png, or JOB/name-2.png and on: a paid picture is never written over."""
    n = 1
    while True:
        out = os.path.join(job_dir(job), "%s%s.png" % (name, "" if n == 1 else "-%d" % n))
        if not os.path.exists(out):
            return out
        n += 1


library = asset_jobs.library    # tools/images/img.py: the picture library every picture is filed in


def picture_and_render(task, job, name):
    """Keeps the task's render and its own drawn picture, if any; returns the files by kind (rendered, generated)."""
    output, kept = task.get("output") or {}, {}
    for field in ("rendered_image_url", "generated_image_url"):
        if output.get(field):
            ext = os.path.splitext(urllib.parse.urlparse(output[field]).path)[1] or ".webp"
            kept[field.split("_")[0]] = out = os.path.join(job_dir(job), "%s-%s%s" % (name, field.split("_")[0], ext))
            urllib.request.urlretrieve(output[field], out)
    return kept


def outline(file):
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "meshy"))
    import meshy
    meshy.outline(file)


def model_args(parser):
    parser.add_argument("--version", default="v3.1-20260211",
                        help="model: v3.1-20260211, v3.0-20250812, v2.5-20250123, or the low-poly P1-20260311")
    parser.add_argument("--faces", type=int, default=3000, help="face_limit; 0 leaves Tripo to choose")
    parser.add_argument("--texture-quality", default="standard", choices=["standard", "detailed"])
    parser.add_argument("--pbr", action="store_true", help="PBR maps (off: the flat look throws them away)")
    parser.add_argument("--no-texture", action="store_true")
    parser.add_argument("--quad", action="store_true")
    parser.add_argument("--smart-low-poly", action="store_true")
    parser.add_argument("--extra", default="", help="more request fields as a JSON object")
    parser.add_argument("--dry", action="store_true")


def model_fields(args):
    body = {"model": args.version, "texture": not args.no_texture, "pbr": args.pbr,
            "texture_quality": args.texture_quality}
    if args.faces:
        body["face_limit"] = args.faces
    if args.quad:
        body["quad"] = True
    if args.smart_low_poly:
        body["smart_low_poly"] = True
    if args.extra:
        body.update(json.loads(args.extra))
    return body


def finish_model(job, task, name="model.glb"):
    out = download(task, os.path.join(job_dir(job), name))
    pictures = picture_and_render(task, job, name.split(".")[0])
    outline(out)
    return pictures


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("balance")
    task = sub.add_parser("task")
    task.add_argument("id")
    image = sub.add_parser("image")
    image.add_argument("job")
    image.add_argument("--prompt", default="")
    image.add_argument("--prompt-file", default="")
    image.add_argument("--ref", action="append", default=[], help="a reference picture (png or jpg), repeatable")
    image.add_argument("--ref-id", action="append", default=[], help="a library picture as reference, repeatable")
    image.add_argument("--model", default=GPT[0], choices=GPT + SEEDREAM, help="seedream costs 5 credits, the others 10")
    image.add_argument("--size", default="2048x2048", help="WIDTHxHEIGHT; 1024x1024 up to 3840x2160")
    image.add_argument("--quality", default="medium", choices=list(PICTURE_PRICES))
    image.add_argument("--transparent", action="store_true", help="no background (a chat_image_2.5 model)")
    image.add_argument("--image-id", default="", help="the name it gets in the picture library")
    image.add_argument("--dear", action="store_true", help="the user agreed to a picture above 10 credits")
    image.add_argument("--dry", action="store_true")
    views = sub.add_parser("views")
    views.add_argument("job")
    views.add_argument("--image", default="")
    views.add_argument("--from-id", default="", help="a library picture")
    views.add_argument("--image-id", default="", help="the library name the four sides are filed under")
    views.add_argument("--dry", action="store_true")
    image3d = sub.add_parser("image3d")
    image3d.add_argument("job")
    image3d.add_argument("--image", help="a local .png or .jpg (copied to JOB/image.png)")
    image3d.add_argument("--from-meshy", help="a Meshy job whose image.png to use, for a like-for-like comparison")
    image3d.add_argument("--image-id", help="a picture of the library (tools/images/img.py list)")
    image3d.add_argument("--orientation", default="", help="align_image: turn the model to face as the picture does")
    model_args(image3d)
    text3d = sub.add_parser("text3d")
    text3d.add_argument("job")
    text3d.add_argument("--prompt", required=True)
    text3d.add_argument("--negative", default="")
    model_args(text3d)
    multi3d = sub.add_parser("multi3d")
    multi3d.add_argument("job")
    for side in ("front", "left", "back", "right"):
        multi3d.add_argument("--" + side)
    model_args(multi3d)
    texture = sub.add_parser("texture")
    texture.add_argument("job")
    texture.add_argument("--from", dest="source", default="", help="the step whose model to texture")
    texture.add_argument("--texture-quality", default="detailed", choices=["standard", "detailed"])
    texture.add_argument("--pbr", action="store_true")
    texture.add_argument("--extra", default="")
    texture.add_argument("--dry", action="store_true")
    imported = sub.add_parser("import")
    imported.add_argument("job")
    imported.add_argument("--model", required=True, help="a glb (or fbx, obj) of our own")
    imported.add_argument("--dry", action="store_true")
    rigcheck = sub.add_parser("rigcheck")
    rigcheck.add_argument("job")
    rigcheck.add_argument("--from", dest="source", default="")
    rig = sub.add_parser("rig")
    rig.add_argument("job")
    rig.add_argument("--from", dest="source", default="")
    rig.add_argument("--type", default="", help="biped, quadruped, ... (rigcheck says which)")
    rig.add_argument("--spec", default="tripo", choices=["tripo", "mixamo", "actorcore", "unity", "unreal", "vrm"],
                     help="bone naming, bipeds only; actorcore, unity, unreal and vrm need v3.0")
    rig.add_argument("--version", default="", help="rig model: v3.0-20260909 for bipeds (the default when "
                     "--type is biped or not given: finger bones), v2.5-20260210 for anything else (its default), "
                     "v1.0-20240301 the old biped rig without fingers")
    rig.add_argument("--dry", action="store_true")
    animate = sub.add_parser("animate")
    animate.add_argument("job")
    animate.add_argument("--anim", action="append", required=True,
                         help="a preset, up to 5: preset:walk for a biped, preset:quadruped:walk, preset:hexapod:walk ...")
    animate.add_argument("--dry", action="store_true")
    args = parser.parse_args()

    model_steps = ("image3d", "text3d", "multi3d", "texture", "import")
    if args.command == "balance":
        print(json.dumps(call("GET", "/account/balance")))
    elif args.command == "task":
        print(json.dumps(call("GET", "/tasks/" + args.id), indent=2))
    elif args.command == "image":
        make_picture(args)
    elif args.command == "views":
        make_views(args)
    elif args.command == "image3d":
        file = os.path.join(MESHY_STORE, args.from_meshy, "image.png") if args.from_meshy else args.image
        if args.image_id:
            file = library().picture(args.image_id)
        if not file or not os.path.exists(file):
            sys.exit("tripo.py: image3d wants --image FILE, --image-id ID or --from-meshy JOB")
        own = os.path.join(job_dir(args.job), "image" + os.path.splitext(file)[1].lower())
        if os.path.abspath(file) != os.path.abspath(own):
            open(own, "wb").write(open(file, "rb").read())
        body = model_fields(args)
        if args.orientation:
            body["orientation"] = args.orientation
        shown = dict(body, input=os.path.abspath(file))
        if args.dry:
            run(args.job, "image3d", "/generation/image-to-model", body, shown, dry=True)
        body["input"] = upload(own)
        task = run(args.job, "image3d", "/generation/image-to-model", body, shown)
        finish_model(args.job, task)
        library().used(file, {"tool": "tripo", "job": args.job, "step": "image3d", "model": args.version,
                              "task": task.get("task_id"), "credits": task.get("credits_consumed")}, args.image_id)
    elif args.command == "text3d":
        body = dict(prompt=args.prompt, **model_fields(args))
        if args.negative:
            body["negative_prompt"] = args.negative
        task = run(args.job, "text3d", "/generation/text-to-model", body, dry=args.dry)
        drawn = finish_model(args.job, task).get("generated")
        if drawn:
            # Tripo draws a picture of its own before the model: the one thing to keep for doing it again elsewhere.
            filed = library().add("unsorted/tripo-" + args.job, drawn, provider="tripo", model=args.version,
                                  how="tripo-text3d", prompt=args.prompt, task=task.get("task_id"),
                                  settings={"negative_prompt": args.negative} if args.negative else {})
            library().used(drawn, {"tool": "tripo", "job": args.job, "step": "text3d", "model": args.version,
                                   "task": task.get("task_id"), "credits": task.get("credits_consumed")}, filed["id"])
    elif args.command == "multi3d":
        sides = [getattr(args, side) for side in ("front", "left", "back", "right")]
        if not sides[0]:
            sys.exit("tripo.py: multi3d wants at least --front")
        views = [(side, f) for side, f in zip(("front", "left", "back", "right"), sides) if f]
        body = model_fields(args)
        shown = dict(body, inputs=[{side: os.path.abspath(f)} for side, f in views])
        if args.dry:
            run(args.job, "multi3d", "/generation/multiview-to-model", body, shown, dry=True)
        body["inputs"] = [{side: upload(f)} for side, f in views]
        task = run(args.job, "multi3d", "/generation/multiview-to-model", body, shown)
        finish_model(args.job, task)
        for f in sides:
            if f:
                library().used(f, {"tool": "tripo", "job": args.job, "step": "multi3d", "model": args.version,
                                   "task": task.get("task_id"), "credits": task.get("credits_consumed") if f == sides[0] else 0})
    elif args.command == "texture":
        source = last_task(args.job, (args.source,) if args.source else model_steps)
        body = {"input": source["id"], "pbr": args.pbr, "texture_quality": args.texture_quality}
        if args.extra:
            body.update(json.loads(args.extra))
        finish_model(args.job, run(args.job, "texture", "/models/texture", body, dry=args.dry), "textured.glb")
    elif args.command == "import":
        own = os.path.join(job_dir(args.job), "source" + os.path.splitext(args.model)[1].lower())
        if os.path.abspath(args.model) != os.path.abspath(own):
            open(own, "wb").write(open(args.model, "rb").read())
        shown = {"input": os.path.abspath(args.model)}
        if args.dry:
            run(args.job, "import", "/models/import", {}, shown, dry=True)
        run(args.job, "import", "/models/import", {"input": upload_model(own)}, shown)
    elif args.command == "rigcheck":
        source = last_task(args.job, (args.source,) if args.source else model_steps)
        done = run(args.job, "rigcheck", "/animations/rig-check", {"input": source["id"]})
        print(json.dumps(done.get("output"), indent=2))
    elif args.command == "rig":
        source = last_task(args.job, (args.source,) if args.source else model_steps)
        version = args.version or ("v2.5-20260210" if args.type and args.type != "biped" else "v3.0-20260909")
        body = {"input": source["id"], "model": version, "rig_type": args.type or "biped", "spec": args.spec,
                "out_format": "glb"}
        done = run(args.job, "rig", "/animations/rig", body, dry=args.dry)
        download(done, os.path.join(job_dir(args.job), "rigged.glb"), ("model_url",))
    elif args.command == "animate":
        source = last_task(args.job, ("rig",))
        if len(args.anim) > 5:
            sys.exit("tripo.py: Tripo retargets at most 5 animations in one task")
        body = {"input": source["id"], "out_format": "glb"}
        if len(args.anim) == 1:
            body["animation"] = args.anim[0]
        else:
            body["animations"] = args.anim
        done = run(args.job, "animate", "/animations/retarget", body, dry=args.dry)
        name = args.anim[0].split(":")[-1] if len(args.anim) == 1 else "set"
        download(done, os.path.join(job_dir(args.job), "anim-%s.glb" % name), ("model_url",))


if __name__ == "__main__":
    main()
