#!/usr/bin/env bash
out="$1" name=prof port=6017 S="${2:-20}"
mkdir -p "$out"; export ENGINE_WORDS="--remote-debug tcp://127.0.0.1:$port"; unset WARM
nproc; free -g | sed -n 2p; ls native/*/bin 2>/dev/null | head
python3 tools/zz/gdprofile.py "$port" "$out/$name" --parts=stand,walk --seconds="$S" > "$out/$name.reader" 2>&1 &
reader=$!
tools/play_server.py start --name="$name" --pictures || exit 1
runs="$(python3 -c 'import sys; sys.path.insert(0, "tools"); from play_server import front; print(front.storage())')/play-server"
leave() { timeout 30 tools/play_server.py do --name="$name" stop > /dev/null; kill $reader 2>/dev/null; cat "$out/$name.reader"; last="$(ls -dt "$runs"/*-"$name" | head -1)"; cp "$last/client.log" "$last/gpu/godot.log" "$out/" 2>/dev/null; tail -4 "$out/client.log" | cut -c1-300; }
trap leave EXIT
for i in $(seq 1 120); do
  timeout 20 tools/play_server.py do --name="$name" ready > "$out/ready" 2>&1 && break
  grep -qE "was not ready after|client is not running" "$out/ready" && { cat "$out/ready"; exit 1; }
  sleep 5
done
grep -q '"ok": true' "$out/ready" || { echo "never ready"; exit 1; }
echo "ready at ${SECONDS} s"
timeout 300 tools/play_server.py do --name="$name" login enter "is 120s session.playing true" "wait 40" > "$out/do" 2>&1
echo "settled at ${SECONDS} s"
touch "$out/$name-stand.start"; for i in $(seq 1 90); do [[ -s "$out/$name-stand.json" ]] && break; sleep 1; done
mapfile -t steps < tools/zz/walk.txt
timeout 200 tools/play_server.py do --name="$name" "${steps[@]:0:12}" >> "$out/do" 2>&1
touch "$out/$name-walk.start"
timeout 200 tools/play_server.py do --name="$name" "${steps[@]:12:60}" >> "$out/do" 2>&1
for i in $(seq 1 60); do [[ -s "$out/$name-walk.json" ]] && break; sleep 1; done
echo "done at ${SECONDS} s"; grep '"ok": false' "$out/do" | cut -c1-250 | head -5
