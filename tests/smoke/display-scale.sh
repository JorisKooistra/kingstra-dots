#!/usr/bin/env bash
# display-scale.sh: schaal van het actieve scherm stap voor stap, nette
# Hyprland-schaal, schermen rechts ervan schuiven mee, kanteling blijft.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
test_dir="$(mktemp -d)"
trap 'rm -rf -- "$test_dir"' EXIT

mkdir -p "$test_dir/bin"
cat > "$test_dir/bin/hyprctl" <<'FAKE'
#!/usr/bin/env bash
cat "$FAKE_MONITORS"
FAKE
chmod +x "$test_dir/bin/hyprctl"
if ! command -v luac >/dev/null 2>&1; then
    printf '#!/bin/sh\nexit 0\n' > "$test_dir/bin/luac"
    chmod +x "$test_dir/bin/luac"
fi

cat > "$test_dir/monitors.json" <<'JSON'
[
 {"name":"eDP-1","width":1920,"height":1080,"refreshRate":60.0,"x":0,"y":0,"scale":1.0,"transform":0,"focused":false,"mirrorOf":"none"},
 {"name":"HDMI-A-1","width":3840,"height":2160,"refreshRate":60.0,"x":1920,"y":0,"scale":1.0,"transform":0,"focused":true,"mirrorOf":"none"},
 {"name":"DP-2","width":1920,"height":1080,"refreshRate":100.0,"x":5760,"y":0,"scale":1.0,"transform":1,"focused":false,"mirrorOf":"none"}
]
JSON

state="$test_dir/monitors-local.lua"
run() {
    # shellcheck disable=SC1007 # lege variabele is bedoeld
    PATH="$test_dir/bin:$PATH" FAKE_MONITORS="$test_dir/monitors.json" \
        KINGSTRA_MONITOR_STATE_FILE="$state" HYPRLAND_INSTANCE_SIGNATURE= \
        "$REPO_ROOT/config/hypr/scripts/display-scale.sh" "$@" >/dev/null
}

run up
grep -q 'output = "HDMI-A-1", mode = "3840x2160@60.000", position = "1920x0", scale = 1.25' "$state"
# 3840/1.25 = 3072 logisch, dus DP-2 schuift van 5760 naar 1920+3072 = 4992.
grep -q 'output = "DP-2", .*position = "4992x0", scale = 1, transform = 1' "$state"
grep -q 'output = "eDP-1", .*position = "0x0", scale = 1 ' "$state"

# 175% deelt 1920x1080 niet in hele pixels: kies de dichtstbijzijnde nette schaal.
run set 1.75 eDP-1
grep -q 'output = "eDP-1", .*scale = 1.66667' "$state"

run reset
grep -q 'output = "HDMI-A-1", .*scale = 1 ' "$state"

printf 'display-scale smoke test: OK\n'
