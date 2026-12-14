#!/usr/bin/env bash
# Sfeer en Instellingen › Uiterlijk roepen kingstra-stijl via dit script aan,
# zodat het direct na een git pull werkt (geen installer-stap nodig).
set -euo pipefail
SCRIPT_REALPATH="$(readlink -f "${BASH_SOURCE[0]}")"
REPO_ROOT="$(cd "$(dirname "$SCRIPT_REALPATH")/../../.." && pwd)"
exec python3 "$REPO_ROOT/config/shared/scripts/kingstra-stijl.py" "$@"
