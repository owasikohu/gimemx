#!/bin/bash
set -euo pipefail

docker compose exec -T mozc-demo bash -euc '
    export DBUS_SESSION_BUS_ADDRESS=$(cat "$XDG_RUNTIME_DIR/session-bus")
    test -f "$XDG_RUNTIME_DIR/ready"
    curl -fsS http://127.0.0.1:6080/vnc.html -o /dev/null
    window=$(timeout 10 xdotool search --sync --onlyvisible --class mousepad | head -n1)
    xdotool windowactivate --sync "$window"
    xdotool key ctrl+n
    sleep 0.5
    fcitx5-remote -s mozc
    fcitx5-remote -o
    [[ $(fcitx5-remote) == 2 && $(fcitx5-remote -n) == mozc ]]
    xdotool type --delay 100 nihongo
    xdotool key --delay 250 space Return
    xdotool key ctrl+a ctrl+c
    sleep 0.2
    actual=$(timeout 3 xclip -selection clipboard -o)
    if [[ "$actual" != 日本語 ]]; then
        printf "Expected 日本語, got %q\n" "$actual" >&2
        exit 1
    fi
    printf "Mousepad committed 日本語 through Fcitx5 and Mozc\n"
'
