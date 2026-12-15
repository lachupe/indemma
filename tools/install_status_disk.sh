#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
systemctl --user is-active --quiet indemma-status.service
storage=$(python3 -B -c 'from bake.shared.paths import storage; print(storage())')
lock=$(python3 -B -c 'from bake.step_folders import lock_path; print(lock_path())')
[[ -d "$storage" && "$storage" = /* && "$lock" = "$storage/bake.lock" && -f "$lock" ]]
state="${XDG_STATE_HOME:-$HOME/.local/state}/indemma-disk"
units="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
mkdir -p "$state" "$units"
install -m 600 tools/status_disk.py "$state/next.py"
mv "$state/next.py" "$state/status_disk.py"
cat > "$units/indemma-disk.service" <<EOF
[Unit]
Description=Indemma coordinator disk maintenance
After=indemma-status.service

[Service]
Type=oneshot
Nice=15
IOSchedulingClass=idle
UMask=0077
TimeoutStartSec=5min
ExecStart=/usr/bin/python3 -I "$state/status_disk.py" --run "$storage" --lock "$lock" --state "$state"
EOF
cat > "$units/indemma-disk.timer" <<EOF
[Unit]
Description=Check Indemma disk space every four hours

[Timer]
OnCalendar=*-*-* 00/4:00:00
Persistent=true

[Install]
WantedBy=timers.target
EOF
systemctl --user daemon-reload
systemctl --user enable --now indemma-disk.timer
systemctl --user start indemma-disk.service
