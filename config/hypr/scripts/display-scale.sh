#!/usr/bin/env bash
# =============================================================================
# display-scale.sh — schaal (zoom) van het scherm onder de muis/focus snel
# groter of kleiner zetten, bijvoorbeeld op een groot presentatiebord.
# =============================================================================
# Gebruik:
#   display-scale.sh up      een stap groter   (Super+Ctrl+=)
#   display-scale.sh down    een stap kleiner  (Super+Ctrl+-)
#   display-scale.sh reset   terug naar 100%   (Super+Ctrl+0)
#   display-scale.sh set 1.5 [SCHERM]
#
# De nieuwe schaal wordt via monitor-apply-save.sh toegepast én opgeslagen in
# monitors-local.lua, dus hij geldt per aansluiting (HDMI-A-1, DP-2, ...) en
# komt terug als je dat scherm later weer aansluit. Schermen rechts van of
# onder het aangepaste scherm schuiven mee, zodat er geen gat of overlap komt.
# Kanteling en spiegelen blijven zoals ze waren.
# =============================================================================
set -euo pipefail

script_dir="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
apply_script="$script_dir/monitor-apply-save.sh"
feedback="$script_dir/feedback.sh"

action="${1:-}"
value="${2:-}"
target="${3:-}"

case "$action" in
    up|down|reset) ;;
    set) [[ "$value" =~ ^[0-9]+([.][0-9]+)?$ ]] || { echo "set heeft een getal nodig, bijv. 1.5" >&2; exit 2; } ;;
    *) echo "Gebruik: ${0##*/} up|down|reset|set SCHAAL [SCHERM]" >&2; exit 2 ;;
esac

command -v hyprctl >/dev/null 2>&1 || { echo "hyprctl ontbreekt" >&2; exit 1; }
monitors_json="$(hyprctl monitors -j 2>/dev/null)" || { echo "hyprctl monitors faalde" >&2; exit 1; }

# Python rekent de nieuwe schaal en de posities uit en geeft per scherm een
# regel "NAAM,MODUS,POSITIE,SCHAAL[,transform,N][,mirror,X]" plus als laatste
# regel "#NAAM PROCENT".
mapfile -t lines < <(MONITORS_JSON="$monitors_json" python3 -I - "$action" "$value" "$target" <<'PY'
import json, os, sys

action, value, target = sys.argv[1], sys.argv[2], sys.argv[3]
mons = json.loads(os.environ["MONITORS_JSON"])
mons = [m for m in mons if not m.get("disabled")]
if not mons:
    sys.exit(1)

STEPS = [1.0, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]

def clean(w, h, wanted):
    """Dichtstbijzijnde schaal die het scherm in hele pixels deelt (1/120-stappen)."""
    base = round(wanted * 120)
    for d in range(0, 61):
        for sign in ((-1, 1) if d else (1,)):
            cand = (base + sign * d) / 120
            if cand < 0.5:
                continue
            lw, lh = w / cand, h / cand
            if abs(lw - round(lw)) < 0.01 and abs(lh - round(lh)) < 0.01:
                return round(cand, 6)
    return wanted

def logical(m, scale=None):
    s = scale or m.get("scale") or 1.0
    w, h = m["width"], m["height"]
    if int(m.get("transform", 0)) % 2 == 1:
        w, h = h, w
    return w / s, h / s

if target:
    cur = next((m for m in mons if m["name"] == target), None)
else:
    cur = next((m for m in mons if m.get("focused")), None)
if cur is None:
    cur = mons[0]

old = float(cur.get("scale") or 1.0)
if action == "reset":
    new = 1.0
elif action == "set":
    new = float(value)
elif action == "up":
    new = next((s for s in STEPS if s > old + 0.05), STEPS[-1])
else:
    lower = [s for s in STEPS if s < old - 0.05]
    new = lower[-1] if lower else STEPS[0]
new = clean(cur["width"], cur["height"], new)

old_w, old_h = logical(cur)
new_w, new_h = logical(cur, new)
dx, dy = round(new_w - old_w), round(new_h - old_h)
cx, cy = cur["x"], cur["y"]

out = []
for m in mons:
    x, y, s = m["x"], m["y"], float(m.get("scale") or 1.0)
    if m["name"] == cur["name"]:
        s = new
    else:
        # Schermen die rechts van of onder dit scherm beginnen schuiven mee.
        if x >= cx + old_w - 1:
            x += dx
        if y >= cy + old_h - 1:
            y += dy
    rate = float(m.get("refreshRate") or 60)
    rule = f'{m["name"]},{m["width"]}x{m["height"]}@{rate:.3f},{int(x)}x{int(y)},{s:g}'
    t = int(m.get("transform", 0))
    if t:
        rule += f",transform,{t}"
    mirror = m.get("mirrorOf") or "none"
    if mirror != "none":
        rule += f",mirror,{mirror}"
    out.append(rule)

for r in out:
    print(r)
print(f'#{cur["name"]} {round(new * 100)}')
PY
)

(( ${#lines[@]} >= 2 )) || { echo "Kon de nieuwe schaal niet berekenen" >&2; exit 1; }

summary="${lines[-1]#\#}"
unset 'lines[-1]'
name="${summary% *}"
percent="${summary##* }"

# monitor-apply-save meldt zelf "Opgeslagen"; die melding is hier overbodig.
notify-send() { :; }
export -f notify-send
"$apply_script" "${lines[@]}"

# Wallpaper opnieuw op schermmaat zetten (zelfde route als bij aansluiten).
if command -v kingstra-wallpaper >/dev/null 2>&1; then
    (timeout --kill-after=2 15 kingstra-wallpaper reload >/dev/null 2>&1 || true) &
fi

if [[ -x "$feedback" ]]; then
    "$feedback" "󰍉" "Schaal ${percent}%" "$name · Super+Ctrl+0 zet terug op 100%" 2400 >/dev/null 2>&1 &
elif command -v notify-send >/dev/null 2>&1; then
    command notify-send -u low "Schaal ${percent}%" "$name" || true
fi
