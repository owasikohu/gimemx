#!/bin/bash
set -euo pipefail

pids=()
ready="$XDG_RUNTIME_DIR/ready"
bus_file="$XDG_RUNTIME_DIR/session-bus"
printf '%s\n' "$DBUS_SESSION_BUS_ADDRESS" > "$bus_file"
cleanup() {
    rm -f "$ready" "$bus_file"
    if (("${#pids[@]}")); then
        kill "${pids[@]}" 2>/dev/null || true
        wait || true
    fi
}
trap cleanup EXIT
trap 'exit 0' INT TERM

Xvfb "$DISPLAY" -screen 0 1280x800x24 -nolisten tcp &
pids+=("$!")
for ((attempt=0; attempt < 50; attempt++)); do
    [[ -S /tmp/.X11-unix/X99 ]] && break
    sleep 0.2
done
test -S /tmp/.X11-unix/X99

openbox &
pids+=("$!")
fcitx5 --disable=wayland,waylandim &
pids+=("$!")
mousepad &
pids+=("$!")
x11vnc -display "$DISPLAY" -listen 127.0.0.1 -rfbport 5900 -forever -shared -nopw -quiet &
pids+=("$!")
websockify --web=/usr/share/novnc 6080 127.0.0.1:5900 &
pids+=("$!")

for ((attempt=0; attempt < 50; attempt++)); do
    for pid in "${pids[@]}"; do kill -0 "$pid"; done
    if timeout 2 fcitx5-remote -s mozc && timeout 2 fcitx5-remote -o &&
       [[ $(timeout 2 fcitx5-remote -n) == mozc ]] &&
       curl -fsS --max-time 2 http://127.0.0.1:6080/vnc.html -o /dev/null; then
        touch "$ready"
        echo 'Mozc demo ready. Try nihongo, Space, Enter in Mousepad.'
        wait -n "${pids[@]}"
        exit 1
    fi
    sleep 0.2
done
echo 'Mozc demo startup timed out' >&2
exit 1
