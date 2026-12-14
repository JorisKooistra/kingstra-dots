#!/usr/bin/env python3
"""kingstra-stijl — het uiterlijk met een paar woorden, plus bewaarde stijlen.

Een stijl is een basisthema (bepaalt de balk) met jouw keuzes erover. De
keuzes gaan als aanpassingen in ~/.local/state/kingstra/theme-overrides/
<thema>.json, net als in Instellingen › Uiterlijk; het thema-bestand zelf
blijft heel. Bewaarde stijlen staan in ~/.local/state/kingstra/stijlen/.
De zes vaste thema's tellen als ingebouwde stijlen; weggooien verbergt ze.

Gebruik:
  kingstra-stijl lijst                 JSON: stijlen en welke nu actief is
  kingstra-stijl stand                 JSON: huidige keuze per knop
  kingstra-stijl zet <knop> <keuze>    hoeken|ruimte|effecten|accent|modus|letter
  kingstra-stijl willekeurig           willekeurige balk (basisthema) en knoppen
                                       (--zelfde-balk: alleen de knoppen)
  kingstra-stijl bewaar [naam]         huidige stand bewaren, print de id
  kingstra-stijl laad <id>             stijl toepassen
  kingstra-stijl weg <id>              stijl weggooien (ingebouwd: verbergen)
  kingstra-stijl herstel <id>          weggegooide stijl terughalen
  kingstra-stijl terug                 stand van vóór de laatste laad/willekeurig
Optie --niet-toepassen: alleen bestanden schrijven, thema niet opnieuw laden.
"""

from __future__ import annotations

import datetime as dt
import json
import os
import random
import re
import shutil
import subprocess
import sys
from pathlib import Path

HOME = Path.home()
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config")
STATE = Path(os.environ.get("XDG_STATE_HOME") or HOME / ".local/state") / "kingstra"
THEMES = CONFIG / "kingstra" / "themes"
THEME_JSON = CONFIG / "kingstra" / "state" / "theme.json"
OVERRIDES = STATE / "theme-overrides"
SETS = STATE / "stijlen"
HIDDEN = SETS / ".verborgen.json"
PREVIOUS = SETS / ".vorige.json"
BIN = SETS / ".prullenbak"

BUILTIN = {"matte": "Matte", "mono": "Mono", "mono-accent": "Mono accent",
           "neon": "Neon", "organic": "Organic", "paper": "Paper"}
PREVIEW = {"mono-accent": "mono"}

# Elke keuze = de themawaarden die hij zet. None = terug naar wat het thema zelf heeft.
# Instellingen › Uiterlijk en Sfeer lezen en schrijven alleen via dit bestand.
KNOBS: dict[str, dict[str, dict[str, object] | None]] = {
    "hoeken": {
        "hoekig": {"appearance.border_radius": 2, "style_profile.widget_radius": 4},
        "zacht": {"appearance.border_radius": 8, "style_profile.widget_radius": 10},
        "gemiddeld": {"appearance.border_radius": 14, "style_profile.widget_radius": 16},
        "rond": {"appearance.border_radius": 22, "style_profile.widget_radius": 24},
    },
    "ruimte": {
        "krap": {"appearance.gaps_in": 2, "appearance.gaps_out": 6,
                 "style_profile.density": "compact", "style_profile.panel_padding": 10},
        "normaal": {"appearance.gaps_in": 5, "appearance.gaps_out": 12,
                    "style_profile.density": "comfortable", "style_profile.panel_padding": 14},
        "ruim": {"appearance.gaps_in": 8, "appearance.gaps_out": 20,
                 "style_profile.density": "airy", "style_profile.panel_padding": 18},
    },
    "effecten": {
        "uit": {"appearance.blur_size": 1, "appearance.blur_passes": 1, "appearance.shadow_opacity": 0.0,
                "material.glow_intensity": 0.0, "style_profile.glass_strength": 0.0},
        "rustig": {"appearance.blur_size": 4, "appearance.blur_passes": 2, "appearance.shadow_opacity": 0.14,
                   "material.glow_intensity": 0.0, "style_profile.glass_strength": 0.04},
        "normaal": None,
        "uitbundig": {"appearance.blur_size": 10, "appearance.blur_passes": 4, "appearance.shadow_opacity": 0.42,
                      "material.glow_intensity": 0.18, "style_profile.glass_strength": 0.28},
    },
    "accent": {str(i): {"matugen.color_index": i} for i in range(4)},
    "modus": {"donker": {"matugen.mode": "dark"}, "licht": {"matugen.mode": "light"}},
}
EFFECT_KEYS = ["appearance.blur_size", "appearance.blur_passes", "appearance.shadow_opacity",
               "material.glow_intensity", "style_profile.glass_strength"]
FONTS = ["Inter", "IBM Plex Sans", "Fira Sans", "Nunito", "Noto Sans", "Space Grotesk"]


def die(msg: str) -> None:
    print(f"kingstra-stijl: {msg}", file=sys.stderr)
    raise SystemExit(1)


def read_json(path: Path, fallback):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return fallback


def write_json(path: Path, data) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    tmp.replace(path)


def current_theme() -> str:
    data = read_json(THEME_JSON, {})
    name = str(data.get("name") or data.get("theme") or "") if isinstance(data, dict) else ""
    return name if name in BUILTIN or (THEMES / f"{name}.toml").exists() else "matte"


def theme_values(theme: str) -> dict:
    try:
        import tomllib
    except ModuleNotFoundError:  # pragma: no cover
        import tomli as tomllib
    try:
        with open(THEMES / f"{theme}.toml", "rb") as f:
            return tomllib.load(f)
    except OSError:
        return {}


def load_overrides(theme: str) -> dict:
    data = read_json(OVERRIDES / f"{theme}.json", {})
    return data if isinstance(data, dict) else {}


def save_overrides(theme: str, data: dict) -> None:
    data = {k: v for k, v in data.items() if isinstance(v, dict) and v}
    path = OVERRIDES / f"{theme}.json"
    if data:
        write_json(path, data)
    elif path.exists():
        path.unlink()


def get(data: dict, dotted: str):
    sec, key = dotted.split(".", 1)
    s = data.get(sec)
    return s.get(key) if isinstance(s, dict) else None


def put(data: dict, dotted: str, value) -> None:
    sec, key = dotted.split(".", 1)
    data.setdefault(sec, {})[key] = value


def drop(data: dict, dotted: str) -> None:
    sec, key = dotted.split(".", 1)
    if isinstance(data.get(sec), dict):
        data[sec].pop(key, None)


def merged(theme: str) -> dict:
    base = theme_values(theme)
    for sec, vals in load_overrides(theme).items():
        if isinstance(vals, dict):
            base.setdefault(sec, {}).update(vals)
    return base


def installed_fonts() -> list[str]:
    try:
        out = subprocess.run(["fc-list", ":", "family"], capture_output=True, text=True, timeout=10).stdout
    except (OSError, subprocess.SubprocessError):
        return []
    have = {part.strip() for line in out.splitlines() for part in line.split(",")}
    return [f for f in FONTS if f in have]


def stand(theme: str) -> dict:
    vals = merged(theme)
    over = load_overrides(theme)
    r = get(vals, "appearance.border_radius")
    r = int(r) if isinstance(r, (int, float)) else 12
    hoeken = "hoekig" if r <= 4 else "zacht" if r <= 10 else "gemiddeld" if r <= 17 else "rond"
    dens = str(get(vals, "style_profile.density") or "comfortable")
    ruimte = {"compact": "krap", "airy": "ruim"}.get(dens, "normaal")
    effecten = "normaal"
    if get(over, "appearance.blur_passes") is not None:
        passes = get(over, "appearance.blur_passes")
        effecten = {1: "uit", 2: "rustig", 4: "uitbundig"}.get(passes, "normaal")
    idx = get(vals, "matugen.color_index")
    accent = str(min(3, max(0, int(idx)))) if isinstance(idx, (int, float)) else "0"
    modus = "licht" if str(get(vals, "matugen.mode") or "dark") == "light" else "donker"
    letter = str(get(vals, "fonts.ui_font") or "")
    return {"thema": theme, "hoeken": hoeken, "ruimte": ruimte, "effecten": effecten,
            "accent": accent, "modus": modus, "letter": letter, "aangepast": bool(over)}


def set_knob(theme: str, knob: str, choice: str) -> None:
    over = load_overrides(theme)
    if knob == "letter":
        if choice not in FONTS and choice != str(get(theme_values(theme), "fonts.ui_font") or ""):
            die(f"onbekend lettertype: {choice}")
        put(over, "fonts.ui_font", choice)
    else:
        opts = KNOBS.get(knob)
        if opts is None or choice not in opts:
            die(f"onbekende keuze: {knob} {choice}")
        if knob == "effecten":
            for k in EFFECT_KEYS:
                drop(over, k)
        values = opts[choice]
        for k, v in (values or {}).items():
            put(over, k, v)
    save_overrides(theme, over)


def apply(theme: str) -> None:
    if "--niet-toepassen" in sys.argv:
        return
    env = dict(os.environ, PATH=f"{HOME}/.local/bin:" + os.environ.get("PATH", ""))
    subprocess.run(["kingstra-theme-switch", theme], env=env, stdout=subprocess.DEVNULL, check=False)


def remember_previous() -> None:
    theme = current_theme()
    write_json(PREVIOUS, {"basis": theme, "aanpassingen": load_overrides(theme)})


def slug(name: str) -> str:
    s = re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")
    return s or "stijl"


def user_sets() -> list[dict]:
    out = []
    if SETS.is_dir():
        for p in sorted(SETS.glob("*.json")):
            if p.name.startswith("."):
                continue
            d = read_json(p, None)
            if isinstance(d, dict) and d.get("basis"):
                d["id"] = p.stem
                out.append(d)
    out.sort(key=lambda d: str(d.get("bewaard", "")))
    return out


def find_set(set_id: str) -> dict:
    if set_id in BUILTIN:
        return {"id": set_id, "naam": BUILTIN[set_id], "basis": set_id, "aanpassingen": {}}
    d = read_json(SETS / f"{set_id}.json", None)
    if not isinstance(d, dict) or not d.get("basis"):
        die(f"stijl niet gevonden: {set_id}")
    d["id"] = set_id
    return d


def lijst() -> dict:
    theme = current_theme()
    over = load_overrides(theme)
    hidden = set(read_json(HIDDEN, []))
    items = [{"id": k, "naam": v, "basis": k, "voorbeeld": PREVIEW.get(k, k), "eigen": False}
             for k, v in BUILTIN.items() if k not in hidden]
    for d in user_sets():
        items.append({"id": d["id"], "naam": d.get("naam") or d["id"], "basis": d["basis"],
                      "voorbeeld": "", "eigen": True})
    actief = ""
    for it in reversed(items):  # eigen stijlen gaan voor als ze gelijk zijn
        aan = {} if not it["eigen"] else (find_set(it["id"]).get("aanpassingen") or {})
        if it["basis"] == theme and aan == over:
            actief = it["id"]
            break
    return {"actief": actief, "thema": theme, "stijlen": items}


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not args:
        print(__doc__.strip())
        return
    cmd, rest = args[0], args[1:]
    theme = current_theme()
    if cmd == "lijst":
        print(json.dumps(lijst(), ensure_ascii=False))
    elif cmd == "stand":
        st = stand(theme)
        st["letters"] = installed_fonts()
        print(json.dumps(st, ensure_ascii=False))
    elif cmd == "zet" and len(rest) == 2:
        set_knob(theme, rest[0], rest[1])
        apply(theme)
    elif cmd == "willekeurig":
        # Ook de balk: een ander basisthema dan nu (uit de niet-verborgen), en
        # alleen de knoppen als je "--zelfde-balk" meegeeft.
        remember_previous()
        if "--zelfde-balk" not in sys.argv:
            hidden = set(read_json(HIDDEN, []))
            pool = [t for t in BUILTIN if t not in hidden and t != theme] or [theme]
            theme = random.choice(pool)
        for knob in ("hoeken", "ruimte", "effecten", "accent", "modus"):
            set_knob(theme, knob, random.choice(list(KNOBS[knob])))
        fonts = installed_fonts()
        if fonts:
            set_knob(theme, "letter", random.choice(fonts))
        print(BUILTIN.get(theme, theme))
        apply(theme)
    elif cmd == "bewaar":
        name = " ".join(rest).strip()
        if not name:
            taken = {d.get("naam") for d in user_sets()}
            n = 1
            while f"Mijn stijl {n}" in taken:
                n += 1
            name = f"Mijn stijl {n}"
        sid, n = slug(name), 2
        base = sid
        while (SETS / f"{sid}.json").exists() or sid in BUILTIN:
            sid, n = f"{base}-{n}", n + 1
        write_json(SETS / f"{sid}.json", {"naam": name, "basis": theme,
                   "aanpassingen": load_overrides(theme),
                   "bewaard": dt.datetime.now().isoformat(timespec="seconds")})
        print(sid)
    elif cmd in ("laad", "terug") and (cmd == "terug" or len(rest) == 1):
        d = read_json(PREVIOUS, None) if cmd == "terug" else find_set(rest[0])
        if not isinstance(d, dict) or not d.get("basis"):
            die("niets om naar terug te gaan")
        if cmd == "laad":
            remember_previous()
        save_overrides(d["basis"], d.get("aanpassingen") or {})
        apply(d["basis"])
    elif cmd == "weg" and len(rest) == 1:
        sid = rest[0]
        if sid in BUILTIN:
            hidden = read_json(HIDDEN, [])
            if sid not in hidden:
                hidden.append(sid)
            write_json(HIDDEN, hidden)
        else:
            src = SETS / f"{sid}.json"
            if not src.exists():
                die(f"stijl niet gevonden: {sid}")
            BIN.mkdir(parents=True, exist_ok=True)
            shutil.move(str(src), str(BIN / src.name))
    elif cmd == "herstel" and len(rest) == 1:
        sid = rest[0]
        hidden = [h for h in read_json(HIDDEN, []) if h != sid]
        write_json(HIDDEN, hidden)
        src = BIN / f"{sid}.json"
        if src.exists():
            shutil.move(str(src), str(SETS / src.name))
    else:
        die("onbekend commando (zie kingstra-stijl zonder argumenten)")


if __name__ == "__main__":
    main()
