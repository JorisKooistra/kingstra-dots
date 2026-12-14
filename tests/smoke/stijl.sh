#!/usr/bin/env bash
# kingstra-stijl: knoppen in woorden, willekeurig, bewaren, laden, weggooien,
# terughalen. Draait tegen een nep-HOME met een nep kingstra-theme-switch.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
test_dir="$(mktemp -d)"
trap 'rm -rf -- "$test_dir"' EXIT

export HOME="$test_dir" XDG_CONFIG_HOME="$test_dir/.config" XDG_STATE_HOME="$test_dir/.local/state"
mkdir -p "$XDG_CONFIG_HOME/kingstra/state" "$HOME/.local/bin"
cp -r "$REPO_ROOT/config/kingstra/themes" "$XDG_CONFIG_HOME/kingstra/"
echo '{"name":"matte"}' > "$XDG_CONFIG_HOME/kingstra/state/theme.json"
cat > "$HOME/.local/bin/kingstra-theme-switch" <<'FAKE'
#!/bin/sh
printf '{"name":"%s"}\n' "$1" > "$XDG_CONFIG_HOME/kingstra/state/theme.json"
FAKE
chmod +x "$HOME/.local/bin/kingstra-theme-switch"

S=(python3 "$REPO_ROOT/config/shared/scripts/kingstra-stijl.py")
field() { python3 -c "import json,sys; print(json.load(sys.stdin)$1)"; }
fail() { echo "FAIL: $*" >&2; exit 1; }

[[ "$("${S[@]}" lijst | field "['actief']")" == matte ]] || fail "matte niet actief"
"${S[@]}" zet hoeken hoekig
"${S[@]}" zet effecten uit
[[ "$("${S[@]}" stand | field "['hoeken']")" == hoekig ]] || fail "hoeken"
[[ "$("${S[@]}" stand | field "['effecten']")" == uit ]] || fail "effecten"
[[ "$("${S[@]}" lijst | field "['actief']")" == "" ]] || fail "aangepast telt nog als matte"
id="$("${S[@]}" bewaar Avond)"
[[ "$id" == avond ]] || fail "id $id"
[[ "$("${S[@]}" lijst | field "['actief']")" == avond ]] || fail "avond niet actief"
"${S[@]}" laad neon
[[ "$("${S[@]}" lijst | field "['thema']")" == neon ]] || fail "neon niet geladen"
"${S[@]}" terug
[[ "$("${S[@]}" lijst | field "['actief']")" == avond ]] || fail "terug"
before="$("${S[@]}" lijst | field "['thema']")"
"${S[@]}" willekeurig >/dev/null
[[ "$("${S[@]}" lijst | field "['thema']")" != "$before" ]] || fail "willekeurig hield dezelfde balk"
"${S[@]}" terug
"${S[@]}" stand >/dev/null
"${S[@]}" zet effecten normaal
python3 -c "import json,sys; d=json.load(open(sys.argv[1])); assert 'blur_passes' not in d.get('appearance',{})" \
    "$XDG_STATE_HOME/kingstra/theme-overrides/matte.json" 2>/dev/null || [[ ! -e "$XDG_STATE_HOME/kingstra/theme-overrides/matte.json" ]] || fail "effecten normaal"
"${S[@]}" weg paper
"${S[@]}" weg avond
ids="$("${S[@]}" lijst | python3 -c "import json,sys; print(' '.join(s['id'] for s in json.load(sys.stdin)['stijlen']))")"
[[ "$ids" != *paper* && "$ids" != *avond* ]] || fail "weg: $ids"
"${S[@]}" herstel paper
"${S[@]}" herstel avond
ids="$("${S[@]}" lijst | python3 -c "import json,sys; print(' '.join(s['id'] for s in json.load(sys.stdin)['stijlen']))")"
[[ "$ids" == *paper* && "$ids" == *avond* ]] || fail "herstel: $ids"
if "${S[@]}" zet hoeken vierkant 2>/dev/null; then fail "onbekende keuze geaccepteerd"; fi
echo "stijl: ok"
