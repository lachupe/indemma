export const meta = {
  name: 'room-reading',
  description: 'Read prepared batches of MUME rooms (TODO R.5): one Sonnet reader a batch, each opens one file and writes one',
  whenToUse: 'After `tools/room_reading.py prepare --all` wrote a run folder; start it with the args `tools/room_reading.py runner-args DIR` prints',
  phases: [
    { title: 'Read', detail: 'one reader a batch: Read the batch file, Write its JSONL', model: 'sonnet' },
  ],
}

// The runner of the room reading (docs/current/map-knowledge.md, "Room readings"). It does no reading itself and keeps no state:
// the batch files are made by `tools/room_reading.py prepare --area=... --all --out-dir=DIR` and what the readers
// write is checked and stored by `tools/room_reading.py check` and `store`. A run is resumable by construction:
// `prepare --skip-done` leaves out every room a stored reading already covers, so the next run reads only the rest.
//
// args (print them with `python3 tools/room_reading.py runner-args DIR [--areas=a,b] [--kinds=o] [--limit=N]`):
//   dir      the run folder (absolute): <name>.txt in it, out/<name>.jsonl written by the readers
//   batches  [[name, rooms], ...] in the order to read them (every area's outdoor batches before any indoor one)
//   date     today's date, YYYY-MM-DD (a script cannot ask the clock)
//   model    the reader's tier for agent(): 'sonnet' (the pilot's recommendation)
//   modelId  what the readers write as reader.model, e.g. 'claude-sonnet-5-5'
//   effort   optional reasoning effort for the readers ('low' ... 'high'); unset inherits the session's
//   width    optional: how many readers at once (unset: the harness's own cap)
//   partsOver  optional: a batch of more rooms than this is written in parts of about 40 (default 45; an
//            elevation-only run, whose lines are short, gets 400 from runner-args)

const dir = args.dir
const batches = args.batches || []
const model = args.model || 'sonnet'
const modelId = args.modelId || 'claude-sonnet-5-5'
const partsOver = args.partsOver || 45

function readerPrompt(name, rooms) {
  const input = `${dir}/${name}.txt`
  const output = `${dir}/out/${name}.jsonl`
  return [
    `Read the file ${input} with ONE Read call. It holds your whole instructions (a reader's prompt), the lore cards and a batch of ${rooms} rooms.`,
    `Do exactly what it says and write your answer, the JSONL lines and nothing else, to ${output}` + (rooms > partsOver ? '.' : ' with ONE Write call'),
    rooms > partsOver
      ? `Write it in parts of about 40 rooms, one Write call a part, in the batch's order: the first to that path, the next to the same path with ".part2" before ".jsonl", then ".part3".`
      : `(only if one call cannot hold all ${rooms} lines: write the first half to that path and the second half to the same path with ".part2" added before ".jsonl").`,
    `Use no other tool, read no other file, run no command, do not check your work afterwards.`,
    `When the file is written, reply with only: done ${rooms}`,
  ].join(' ')
}

phase('Read')
log(`${batches.length} batches, ${batches.reduce((sum, b) => sum + b[1], 0)} rooms, readers on ${model}`)

const options = { phase: 'Read', model }
if (args.effort) options.effort = args.effort

const read = (batch) =>
  agent(readerPrompt(batch[0], batch[1]), { ...options, label: `${batch[0]} (${batch[1]})` })
    .then((text) => ({ name: batch[0], rooms: batch[1], reply: String(text || '').trim().slice(0, 80) }))

// args.width readers at a time, in waves, when it is given (the machine's or the plan's limit); else as many as the
// harness runs at once (at most 16).
let results = []
if (args.width > 0) {
  for (let at = 0; at < batches.length; at += args.width) {
    results = results.concat(await parallel(batches.slice(at, at + args.width).map((batch) => () => read(batch))))
    log(`${Math.min(at + args.width, batches.length)} of ${batches.length} batches read`)
  }
} else {
  results = await pipeline(batches, read)
}

const missing = batches.filter((b, n) => !results[n]).map((b) => b[0])
const odd = results.filter(Boolean).filter((r) => !r.reply.startsWith('done')).map((r) => `${r.name}: ${r.reply}`)
if (missing.length) log(`${missing.length} readers returned nothing: ${missing.slice(0, 10).join(', ')}`)
if (odd.length) log(`${odd.length} readers did not say "done": ${odd.slice(0, 5).join(' | ')}`)

return {
  batches: batches.length,
  read: results.filter(Boolean).length,
  missing,
  odd,
  next: `python3 tools/room_reading.py check --map=<map> --prompt=<rr-N> --failed=${dir}/again.txt ${dir}/out ; ` +
    `python3 tools/room_reading.py store --map=<map> ${dir}/out ; then prepare --skip-done=data/world/readings for what is left`,
}
