#!/usr/bin/env bash
# =============================================================================
# capture.sh — opnemen, tekst uit beeld en kleur kiezen (vastleg-studio)
# =============================================================================
# Gebruik:
#   capture.sh record [area|window|full] [--audio]   opname starten, of stoppen als hij loopt
#   capture.sh record-stop
#   capture.sh ocr                                   tekst uit een gebied naar het klembord
#   capture.sh color                                 kleur onder de muis (hex) naar het klembord
#   capture.sh status                                {"recording":bool,"since":epoch,"file":...}
#
# Schermafbeeldingen zelf blijven in screenshot.sh. Tijdens een opname toont
# het eiland een rode stip (island-probe.sh ziet wf-recorder).
# =============================================================================
set -uo pipefail

RUNTIME="${XDG_RUNTIME_DIR:-/tmp}"
STATE="$RUNTIME/kingstra-recording.json"
PID_FILE="$RUNTIME/kingstra-recording.pid"
VIDEO_DIR="$(xdg-user-dir VIDEOS 2>/dev/null || echo "$HOME/Videos")/Opnames"

feedback() {
    local token tmp
    token="$(date +%s%3N)$RANDOM"
    tmp="$(mktemp /tmp/kingstra-feedback.json.XXXXXX)" || return 0
    jq -nc --arg token "$token" --arg icon "$1" --arg title "$2" --arg detail "$3" \
        --argjson timeout "${4:-2400}" --arg urgency "${5:-normal}" \
        '{token:$token, icon:$icon, title:$title, detail:$detail, timeout:$timeout, urgency:$urgency}' > "$tmp" \
        && mv -f "$tmp" /tmp/kingstra-feedback.json
}

need() {
    command -v "$1" >/dev/null 2>&1 && return 0
    feedback "󰅙" "$2" "$1 ontbreekt; draai kingstra update" 4000 critical
    exit 127
}

# Geometrie "x,y wxh" voor grim/wf-recorder.
geometry() {
    case "$1" in
        window)
            hyprctl activewindow -j 2>/dev/null \
                | jq -r 'select(.at != null) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"'
            ;;
        full)
            # Logisch formaat: bij een gedraaid scherm (transform 1/3/5/7)
            # wisselen breedte en hoogte.
            hyprctl monitors -j 2>/dev/null \
                | jq -r '.[] | select(.focused)
                    | ((.width / .scale) | floor) as $w | ((.height / .scale) | floor) as $h
                    | if (.transform % 2) == 1 then "\(.x),\(.y) \($h)x\($w)" else "\(.x),\(.y) \($w)x\($h)" end'
            ;;
        *)
            need slurp "Vastleggen mislukt"
            slurp -d 2>/dev/null
            ;;
    esac
}

# wf-recorder neemt maar één scherm tegelijk op. Snijdt "x,y wxh" bij tot het
# scherm waar het gebied begint en geeft "naam transform x,y wxh" terug.
clip_to_monitor() {
    local geo="$1" x y w h
    [[ "$geo" =~ ^(-?[0-9]+),(-?[0-9]+)\ ([0-9]+)x([0-9]+)$ ]] || return 1
    x="${BASH_REMATCH[1]}" y="${BASH_REMATCH[2]}" w="${BASH_REMATCH[3]}" h="${BASH_REMATCH[4]}"
    hyprctl monitors -j 2>/dev/null | jq -r --argjson x "$x" --argjson y "$y" \
        --argjson w "$w" --argjson h "$h" '
        def rect: ((.width / .scale) | floor) as $mw | ((.height / .scale) | floor) as $mh
            | if (.transform % 2) == 1 then {x, y, w: $mh, h: $mw} else {x, y, w: $mw, h: $mh} end;
        def inside($px; $py): (rect) as $r
            | $px >= $r.x and $px < ($r.x + $r.w) and $py >= $r.y and $py < ($r.y + $r.h);
        ([.[] | select(inside($x; $y))]
            + [.[] | select(inside($x + ($w / 2 | floor); $y + ($h / 2 | floor)))]
            + [.[] | select(.focused)])[0]
        | select(. != null)
        | (rect) as $r
        | ([$x, $r.x] | max) as $x1 | ([$y, $r.y] | max) as $y1
        | ([$x + $w, $r.x + $r.w] | min) as $x2 | ([$y + $h, $r.y + $r.h] | min) as $y2
        | select($x2 - $x1 >= 2 and $y2 - $y1 >= 2)
        | "\(.name) \(.transform) \($x1),\($y1) \($x2 - $x1)x\($y2 - $y1)"'
}

recording() {
    [[ -f "$PID_FILE" ]] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null
}

record_start() {
    local target="${1:-area}" audio="${2:-}" geo raw clip mon transform geo_x geo_wh file log
    need wf-recorder "Opnemen mislukt"
    geo="$(geometry "$target")" || exit 0
    [[ -n "$geo" ]] || exit 0
    raw="$geo"
    clip="$(clip_to_monitor "$geo")"
    if [[ -z "$clip" ]]; then
        feedback "󰅙" "Opnemen mislukt" "Kon geen scherm bij dit gebied vinden" 4000 critical
        exit 1
    fi
    read -r mon transform geo_x geo_wh <<<"$clip"
    geo="$geo_x $geo_wh"
    mkdir -p "$VIDEO_DIR"
    file="$VIDEO_DIR/opname_$(date '+%Y%m%d_%H%M%S').mp4"
    local -a args=(-f "$file")
    if [[ "$target" == "full" ]]; then
        args+=(-o "$mon")
    else
        args+=(-g "$geo")
    fi
    # Hyprland levert frames van een gedraaid scherm al rechtop, maar meldt de
    # draaiing toch; wf-recorder draait dan nog een keer (video komt gekanteld
    # uit). Een eigen filter met "hflip" erin schakelt dat uit; twee keer
    # spiegelen laat het beeld zoals het is.
    if [[ "$transform" != "0" ]]; then
        args+=(-F "hflip,hflip")
    fi
    if [[ "$audio" == "--audio" ]] && command -v pactl >/dev/null 2>&1; then
        # Geluid van de computer zelf (wat je hoort), niet de microfoon.
        args+=("--audio=$(pactl get-default-sink).monitor")
    fi
    log="${XDG_CACHE_HOME:-$HOME/.cache}/kingstra/wf-recorder.log"
    mkdir -p "$(dirname "$log")"
    : > "$log"
    rm -f "$PID_FILE"
    # shellcheck disable=SC2016 # draait in de binnenste sh
    setsid -f sh -c 'echo $$ > "$1"; shift; exec wf-recorder "$@"' sh "$PID_FILE" "${args[@]}" </dev/null >/dev/null 2>"$log"
    # wf-recorder stopt meteen als hij het scherm niet kan pakken; pas daarna
    # zeggen dat de opname loopt.
    sleep 0.8
    if ! recording; then
        rm -f "$PID_FILE" "$file"
        printf '{"recording":false}\n' > "$STATE"
        local why
        why="$(grep -iE "fail|error|not " "$log" | tail -1 | cut -c1-90)"
        feedback "󰅙" "Opnemen mislukt" "${why:-wf-recorder stopte meteen (zie $log)}" 5000 critical
        exit 1
    fi
    jq -nc --arg file "$file" --argjson since "$(date +%s)" '{recording:true, since:$since, file:$file}' > "$STATE"
    if [[ "$target" != "full" && "$geo" != "$raw" ]]; then
        feedback "󰑋" "Opname loopt (alleen $mon)" "Eén scherm tegelijk; nog eens opnemen stopt hem" 3200
    else
        feedback "󰑋" "Opname loopt" "Nog eens opnemen (of de stop in de studio) stopt hem" 2600
    fi
}

record_stop() {
    recording || { rm -f "$PID_FILE"; return 0; }
    local pid file
    pid="$(cat "$PID_FILE")"
    file="$(jq -r '.file // empty' "$STATE" 2>/dev/null)"
    kill -INT "$pid" 2>/dev/null
    for _ in $(seq 1 40); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
    rm -f "$PID_FILE"
    printf '{"recording":false}\n' > "$STATE"
    [[ -n "$file" && -f "$file" ]] || return 0
    # Melding met knoppen, zoals de voorbeeldkaart na een schermafbeelding.
    (
        action="$(notify-send -a "Vastleggen" -i video-x-generic \
            -A open="Afspelen" -A folder="Map openen" \
            "Opname opgeslagen" "$(basename "$file")" 2>/dev/null)"
        case "$action" in
            open) xdg-open "$file" ;;
            folder) xdg-open "$(dirname "$file")" ;;
        esac
    ) >/dev/null 2>&1 &
    disown
}

ocr() {
    need grim "Tekst kopiëren mislukt"
    need tesseract "Tekst kopiëren mislukt"
    local geo text langs="nld+eng"
    geo="$(geometry area)" || exit 0
    [[ -n "$geo" ]] || exit 0
    # Zonder Nederlandse taaldata alleen Engels.
    tesseract --list-langs 2>/dev/null | grep -qx nld || langs="eng"
    text="$(grim -g "$geo" - | tesseract stdin stdout -l "$langs" 2>/dev/null | sed -e 's/[[:space:]]*$//' | sed -e '/./,$!d')"
    if [[ -z "${text//[[:space:]]/}" ]]; then
        feedback "󰈙" "Geen tekst gevonden" "Probeer een groter of scherper stuk" 2400 warning
        return 0
    fi
    printf '%s' "$text" | wl-copy
    feedback "󰈙" "Tekst gekopieerd" "$(printf '%s' "$text" | tr '\n' ' ' | cut -c1-70)" 2600
}

color() {
    need hyprpicker "Kleur kiezen mislukt"
    local hex
    hex="$(hyprpicker -f hex -n 2>/dev/null | tr -d '[:space:]')"
    [[ -n "$hex" ]] || exit 0
    printf '%s' "$hex" | wl-copy
    feedback "󰈊" "Kleur $hex" "Staat op je klembord" 2400
}

case "${1:-}" in
    record) if recording; then record_stop; else record_start "${2:-area}" "${3:-}"; fi ;;
    record-stop) record_stop ;;
    ocr) ocr ;;
    color) color ;;
    status)
        if recording; then cat "$STATE"; else printf '{"recording":false}\n'; fi
        ;;
    *) sed -n '3,12p' "$0"; exit 2 ;;
esac
