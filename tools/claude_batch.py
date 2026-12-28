#!/usr/bin/env python3
"""Readings through the Claude Message Batches API: half the price of a live call, run in the background, paid
from the API credit instead of the Claude Code plan's 5-hour slots. A job tool
(tools/model_writeup.py prepare) writes a RUN folder; this tool sends it, waits and fetches; the job tool checks and
stores what came back. This tool never reads the answers; it only moves them.

The RUN folder:
  job.json        {"model", "effort" (low .. max, optional), "max_tokens" (the default), "system_file" (the prompt
                  every request shares, sent cached), "out_tokens" (optional: the expected answer per request, for
                  the estimate), "note"}
  requests.jsonl  one request a line: {"id": "<the job's name for it>", "file": "in/<id>.txt" (the user message),
                  "max_tokens": N (optional), "images": [paths] (optional: pictures sent before the text)}
  state.json      written here: every batch sent, with its custom ids (q000001 ...) mapped to the job's ids
  out/<id>.txt    the answer's text; out/<id>.meta.json its stop reason, usage and model
  failed.json     written by fetch: the ids that errored, expired, were refused or cut off (max_tokens)

Commands:
  estimate RUN               the input tokens (characters / 3.6, no tokenizer) and what the run would cost
  submit RUN --yes           sends every request with no answer yet and none in a batch still running, in batches
                             of at most --chunk requests; without --yes only prints what it would send and its cost.
                             --limit N sends the first N only (a pilot); --only FILE the ids listed in FILE (one a
                             line, e.g. a job tool's list of readings that failed their check); --redo also sends
                             those with an answer (an answer is replaced when it comes back).
  status RUN                 the batches and their counts
  fetch RUN                  writes the answers of every ended batch not fetched yet; prints the tokens and the cost
  wait RUN                   polls every --every seconds (default 120) until no batch runs, fetching as they end
  cancel RUN                 cancels the batches still running

The key: an API key from console.anthropic.com (the workspace that holds the credit), in ~/.config/indemma/anthropic_key
(mode 600; the file is the default so that the key is never exported to the shell, where Claude Code itself would
take it and bill its sessions to the credit), or in INDEMMA_ANTHROPIC_KEY. ANTHROPIC_BASE_URL is honoured when set. Standard library only, as the other tools here (no SDK is installed).

Usage:
  python3 tools/claude_batch.py estimate RUN
  python3 tools/claude_batch.py submit RUN [--limit=5] [--only=FILE] [--redo] [--yes]
  python3 tools/claude_batch.py wait RUN
"""
import argparse
import base64
import datetime
import json
import os
import sys
import time
import urllib.error
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402

API = os.environ.get('ANTHROPIC_BASE_URL', 'https://api.anthropic.com').rstrip('/')
VERSION = '2023-06-01'
CHARS_PER_TOKEN = 3.6
# Per million tokens, input and output, at the full price (2026-09-25); a batch pays half. A cache write costs 1.25
# times the input price, a cache read a tenth.
PRICES = {'claude-opus-5-6': (4.0, 20.0), 'claude-sonnet-5-6': (2.0, 10.0),
          'claude-opus-5-5': (4.0, 20.0), 'claude-sonnet-5-5': (2.0, 10.0), 'claude-haiku-4-5': (1.0, 5.0),
          'claude-haiku-5-5': (0.10, 0.50),
          'claude-fable-5-1': (10.0, 50.0), 'claude-fable-5-2': (8.0, 40.0)}
BATCH_DISCOUNT = 0.5
CHUNK = 2000                 # requests a batch: far under the API's 100,000 and 256 MB, and a failed send loses little
NO_EFFORT = ('claude-haiku-4-5',)


# --- The run folder -------------------------------------------------------------------------------------------

def load_run(run):
    job = store_paths.read_json(os.path.join(run, 'job.json'), missing_ok=True)
    if not job:
        raise SystemExit('%s: no job.json' % run)
    with open(os.path.join(run, job['system_file']), encoding='utf-8') as handle:
        system = handle.read()
    requests = []
    with open(os.path.join(run, 'requests.jsonl'), encoding='utf-8') as handle:
        for line in handle:
            if line.strip():
                requests.append(json.loads(line))
    state = store_paths.read_json(os.path.join(run, 'state.json'), missing_ok=True, default={'batches': []})
    return job, system, requests, state


def answered(run, rid):
    return os.path.exists(os.path.join(run, 'out', '%s.txt' % rid))


def running_ids(state):
    return {rid for batch in state['batches'] if not batch.get('fetched') for rid in batch['ids'].values()}


def user_text(run, request):
    with open(os.path.join(run, request['file']), encoding='utf-8') as handle:
        return handle.read()


# --- The money ------------------------------------------------------------------------------------------------

def cost(model, tokens_in, tokens_out, cache_write=0, cache_read=0, batch=True):
    price_in, price_out = PRICES.get(model, PRICES['claude-opus-5-6'])
    scale = BATCH_DISCOUNT if batch else 1.0
    return scale * (tokens_in * price_in + cache_write * price_in * 1.25 + cache_read * price_in * 0.1
                    + tokens_out * price_out) / 1e6


def estimate(run, job, system, requests):
    # A picture costs about (width x height) / 750 tokens, at most about 1,600 once the API scales it down.
    tokens_in = sum((len(system) + len(user_text(run, r))) / CHARS_PER_TOKEN + 1600 * len(r.get('images', []))
                    for r in requests)
    tokens_out = sum(r.get('out_tokens', job.get('out_tokens', 1000)) for r in requests)
    return int(tokens_in), int(tokens_out), cost(job['model'], tokens_in, tokens_out)


# --- The API --------------------------------------------------------------------------------------------------

KEY_FILE = store_paths.user_config('anthropic_key')


def api_key():
    key = store_paths.env('ANTHROPIC_KEY')
    if not key and os.path.exists(KEY_FILE):
        with open(KEY_FILE, encoding='utf-8') as handle:
            key = handle.read().strip()
    if not key:
        raise SystemExit('no API key: put it in %s (chmod 600) or INDEMMA_ANTHROPIC_KEY' % KEY_FILE)
    return key


def call(method, path, body=None, raw=False):
    key = api_key()
    data = json.dumps(body).encode('utf-8') if body is not None else None
    req = urllib.request.Request(API + path, data=data, method=method, headers={
        'x-api-key': key, 'anthropic-version': VERSION, 'content-type': 'application/json'})
    for attempt in range(5):
        try:
            with urllib.request.urlopen(req, timeout=600) as response:
                payload = response.read()
            return payload if raw else json.loads(payload)
        except urllib.error.HTTPError as error:
            detail = error.read().decode('utf-8', 'replace')[:2000]
            if error.code in (429, 500, 502, 503, 529) and attempt < 4:
                time.sleep(int(error.headers.get('retry-after') or 10 * (attempt + 1)))
                continue
            raise SystemExit('%s %s: HTTP %d %s' % (method, path, error.code, detail))
        except urllib.error.URLError as error:
            if attempt < 4:
                time.sleep(10 * (attempt + 1))
                continue
            raise SystemExit('%s %s: %s' % (method, path, error))


def image_block(path):
    kind = {'.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.png': 'image/png', '.webp': 'image/webp'}[os.path.splitext(path)[1].lower()]
    with open(path, 'rb') as handle:
        data = base64.b64encode(handle.read()).decode('ascii')
    return {'type': 'image', 'source': {'type': 'base64', 'media_type': kind, 'data': data}}


def params_of(job, system, request, text):
    content = text
    if request.get('images'):
        content = [image_block(path) for path in request['images']] + [{'type': 'text', 'text': text}]
    params = {'model': job['model'], 'max_tokens': request.get('max_tokens', job.get('max_tokens', 16000)),
              'system': [{'type': 'text', 'text': system, 'cache_control': {'type': 'ephemeral'}}],
              'messages': [{'role': 'user', 'content': content}]}
    if job.get('effort') and job['model'] not in NO_EFFORT:
        params['output_config'] = {'effort': job['effort']}
    return params


# --- The commands ---------------------------------------------------------------------------------------------

def cmd_estimate(a):
    job, system, requests, state = load_run(a.run)
    left = [r for r in requests if not answered(a.run, r['id'])]
    for name, rows in (('all', requests), ('not answered', left)):
        tokens_in, tokens_out, dollars = estimate(a.run, job, system, rows)
        print('%-13s %5d requests: about %d tokens in, %d out (a guess) on %s: about $%.2f in a batch' % (
            name, len(rows), tokens_in, tokens_out, job['model'], dollars))
    print('Thinking is billed as output and is not in the guess: count up to twice the output for effort high.')
    return 0


def cmd_submit(a):
    job, system, requests, state = load_run(a.run)
    busy = running_ids(state)
    only = None
    if a.only:
        with open(a.only, encoding='utf-8') as handle:
            only = {line.strip() for line in handle if line.strip()}
    todo = [r for r in requests if r['id'] not in busy and (a.redo or not answered(a.run, r['id']))
            and (only is None or r['id'] in only)]
    if a.limit:
        todo = todo[:a.limit]
    tokens_in, tokens_out, dollars = estimate(a.run, job, system, todo)
    print('%d requests to send (%d in a running batch, %d answered): about %d tokens in, %d out; about $%.2f on %s' % (
        len(todo), len(busy), sum(1 for r in requests if answered(a.run, r['id'])), tokens_in, tokens_out, dollars,
        job['model']))
    if job.get('max_dollars') and dollars > job['max_dollars']:
        print('REFUSED: about $%.2f is over the run\'s max_dollars of $%.2f (job.json)' % (dollars, job['max_dollars']))
        return 1
    if not todo or not a.yes:
        if todo:
            print('Nothing sent: add --yes to send.')
        return 0
    serial = sum(len(b['ids']) for b in state['batches'])
    for start in range(0, len(todo), a.chunk):
        chunk = todo[start:start + a.chunk]
        ids, body = {}, []
        for request in chunk:
            serial += 1
            custom = 'q%06d' % serial
            ids[custom] = request['id']
            body.append({'custom_id': custom, 'params': params_of(job, system, request, user_text(a.run, request))})
        batch = call('POST', '/v1/messages/batches', {'requests': body})
        state['batches'].append({'id': batch['id'], 'sent': datetime.datetime.now().isoformat(timespec='seconds'),
                                 'model': job['model'], 'ids': ids, 'status': batch.get('processing_status')})
        store_paths.write_json(os.path.join(a.run, 'state.json'), state)
        print('sent %s: %d requests' % (batch['id'], len(chunk)))
    return 0


def refresh(a, state):
    for batch in state['batches']:
        if batch.get('fetched'):
            continue
        info = call('GET', '/v1/messages/batches/%s' % batch['id'])
        batch['status'] = info['processing_status']
        batch['counts'] = info.get('request_counts')
        batch['results_url'] = info.get('results_url')
    store_paths.write_json(os.path.join(a.run, 'state.json'), state)


def cmd_status(a):
    job, system, requests, state = load_run(a.run)
    refresh(a, state)
    for batch in state['batches']:
        print('%s %s %-11s %s' % (batch['id'], batch['sent'], 'fetched' if batch.get('fetched') else batch['status'],
                                  json.dumps(batch.get('counts') or {})))
    print('%d of %d requests answered' % (sum(1 for r in requests if answered(a.run, r['id'])), len(requests)))
    return 0


def cmd_fetch(a, quiet=False):
    job, system, requests, state = load_run(a.run)
    refresh(a, state)
    out = os.path.join(a.run, 'out')
    os.makedirs(out, exist_ok=True)
    failed = store_paths.read_json(os.path.join(a.run, 'failed.json'), missing_ok=True, default={})
    usage = store_paths.read_json(os.path.join(a.run, 'usage.json'), missing_ok=True, default={'input': 0, 'output': 0, 'cache_write': 0, 'cache_read': 0,
                                                           'dollars': 0.0})
    got = 0
    for batch in state['batches']:
        if batch.get('fetched') or batch['status'] != 'ended' or not batch.get('results_url'):
            continue
        payload = call('GET', batch['results_url'].replace(API, ''), raw=True) if batch['results_url'].startswith(API) \
            else call('GET', '/v1/messages/batches/%s/results' % batch['id'], raw=True)
        for line in payload.decode('utf-8').splitlines():
            if not line.strip():
                continue
            row = json.loads(line)
            rid = batch['ids'].get(row['custom_id'], row['custom_id'])
            result = row['result']
            if result['type'] != 'succeeded':
                failed[rid] = {'why': result['type'], 'error': result.get('error'), 'batch': batch['id']}
                continue
            message = result['message']
            text = ''.join(block.get('text', '') for block in message['content'] if block.get('type') == 'text')
            u = message.get('usage', {})
            for field, name in (('input_tokens', 'input'), ('output_tokens', 'output'),
                                ('cache_creation_input_tokens', 'cache_write'), ('cache_read_input_tokens', 'cache_read')):
                usage[name] += u.get(field) or 0
            usage['dollars'] += cost(message.get('model', batch['model']), u.get('input_tokens') or 0,
                                     u.get('output_tokens') or 0, u.get('cache_creation_input_tokens') or 0,
                                     u.get('cache_read_input_tokens') or 0)
            meta = {'stop_reason': message.get('stop_reason'), 'stop_details': message.get('stop_details'),
                    'usage': u, 'model': message.get('model'), 'batch': batch['id']}
            store_paths.write_json(os.path.join(out, '%s.meta.json' % rid), meta)
            if message.get('stop_reason') in ('max_tokens', 'refusal') or not text.strip():
                failed[rid] = {'why': message.get('stop_reason') or 'empty', 'batch': batch['id']}
                continue
            with open(os.path.join(out, '%s.txt' % rid), 'w', encoding='utf-8') as handle:
                handle.write(text)
            failed.pop(rid, None)
            got += 1
        batch['fetched'] = datetime.datetime.now().isoformat(timespec='seconds')
        store_paths.write_json(os.path.join(a.run, 'state.json'), state)
    store_paths.write_json(os.path.join(a.run, 'failed.json'), failed)
    store_paths.write_json(os.path.join(a.run, 'usage.json'), usage)
    if got or not quiet:
        print('%d answers written; %d failed in all (failed.json); so far %d tokens in (%d cache writes, %d cache reads), '
              '%d out: about $%.2f' % (got, len(failed), usage['input'], usage['cache_write'], usage['cache_read'],
                                       usage['output'], usage['dollars']))
    return 0


def cmd_wait(a):
    while True:
        job, system, requests, state = load_run(a.run)
        cmd_fetch(a, quiet=True)
        job, system, requests, state = load_run(a.run)
        left = [b for b in state['batches'] if not b.get('fetched')]
        if not left:
            print('no batch running')
            return cmd_fetch(a)
        counts = [b.get('counts') or {} for b in left]
        print('%s: %d batches running, %d requests processing' % (
            datetime.datetime.now().strftime('%H:%M'), len(left), sum(c.get('processing', 0) for c in counts)), flush=True)
        time.sleep(a.every)


def cmd_cancel(a):
    job, system, requests, state = load_run(a.run)
    for batch in state['batches']:
        if not batch.get('fetched') and batch.get('status') != 'ended':
            info = call('POST', '/v1/messages/batches/%s/cancel' % batch['id'], {})
            print('%s %s' % (batch['id'], info.get('processing_status')))
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('command', choices=('estimate', 'submit', 'status', 'fetch', 'wait', 'cancel'))
    ap.add_argument('run')
    ap.add_argument('--yes', action='store_true')
    ap.add_argument('--limit', type=int, default=0)
    ap.add_argument('--only')
    ap.add_argument('--redo', action='store_true')
    ap.add_argument('--chunk', type=int, default=CHUNK)
    ap.add_argument('--every', type=int, default=120)
    a = ap.parse_args(argv)
    return {'estimate': cmd_estimate, 'submit': cmd_submit, 'status': cmd_status, 'fetch': cmd_fetch,
            'wait': cmd_wait, 'cancel': cmd_cancel}[a.command](a)


if __name__ == '__main__':
    sys.exit(main())
