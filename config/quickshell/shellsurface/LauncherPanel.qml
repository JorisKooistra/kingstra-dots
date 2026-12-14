import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import ".."
import "../settings/SettingIndex.js" as SettingIndex
import "MenuTree.js" as MenuTree

// App-launcher die vanaf de onderkant van het scherm uitgroeit, in dezelfde
// chrome-taal als de bar. De desktop-entries komen uit list-apps.py; de
// Quickshell DesktopEntries-API levert op dit systeem geen resultaten.
//
// FocusScope, geen Item: het paneel wordt via een Loader in de PanelHost
// geladen en een Loader geeft toetsenbordfocus niet vanzelf door aan zijn
// inhoud. Daardoor bleef de focus op de PanelHost hangen — Escape kwam wel
// aan, maar getypte tekens bereikten het zoekveld nooit. Als scope kan de
// host hier focus aan geven, die dan bij searchInput (focus: true) landt.
FocusScope {
    id: root

    MatugenColors { id: mocha }

    property var allApps: []
    property var usageCounts: ({})
    property var lastLaunchTimes: ({})
    property var pinnedIds: []
    // Laatst gebruikte menuacties en instellingen (bij een leeg zoekveld
    // bovenaan) en emoji (bij ':' zonder woord). Eigen klein bestand.
    property var recentItems: []
    property var recentEmoji: []
    readonly property int maxRecentItems: 4
    readonly property int maxRecentEmoji: 16
    property int maxPinnedApps: 3
    property string query: ""
    property int selectedIndex: 0
    property string selectedResultKey: ""
    property string selectionContext: ""
    property bool helpOpen: false
    readonly property int preferredPanelWidth: 540
    readonly property int preferredPanelHeight: 28 + 44 + 10 + Math.min(7, Math.max(1, results.length)) * 46
        + visibleHeaderCount * groupHeaderHeight
    // Groepkopjes (Apps, Acties, Vensters…) staan in de rij zelf, boven de
    // eerste rij van een nieuwe groep. Alleen als er meer dan één groep is.
    readonly property int groupHeaderHeight: 24
    readonly property bool showGroups: {
        let seen = "";
        for (let i = 0; i < results.length; i++) {
            let g = results[i].group || "";
            if (g === "") return false;
            if (seen !== "" && g !== seen) return true;
            seen = g;
        }
        return false;
    }
    readonly property int visibleHeaderCount: {
        if (!showGroups) return 0;
        let n = 0;
        let rows = Math.min(7, results.length);
        for (let i = 0; i < rows; i++)
            if (i === 0 || results[i].group !== results[i - 1].group) n++;
        return n;
    }
    function groupTitleAt(index) {
        if (!showGroups || index < 0 || index >= results.length) return "";
        let g = results[index].group || "";
        return index === 0 || results[index - 1].group !== g ? g : "";
    }
    property alias searchText: searchInput.text
    // Een stilstaande muis mag de toetsenbordselectie niet overnemen. De
    // lijst schuift tijdens het typen onder de cursor door en vuurt dan
    // onEntered, alsof je die rij bewust aanwees. Alleen echte beweging telt.
    property bool pointerLive: false
    property real pointerX: -1
    property real pointerY: -1
    function notePointer(x, y) {
        if (pointerX < 0) {
            pointerX = x;
            pointerY = y;
            return false;
        }
        let dx = x - pointerX;
        let dy = y - pointerY;
        if (dx * dx + dy * dy < 16)
            return false;
        pointerX = x;
        pointerY = y;
        pointerLive = true;
        return true;
    }
    readonly property var quickActions: [
        { icon: "󰒓", label: "Instellingen", detail: "Shell en systeem", target: "settings" },
        { icon: "󰏘", label: "Thema", detail: "Kleur en vorm · instellingen", target: "settings", page: "thema" },
        { icon: "󰓃", label: "Media", detail: "Nu afspelen", target: "music" },
        { icon: "󰍹", label: "Schermen", detail: "Indeling en profielen", target: "monitors" },
        { icon: "󰊢", label: "Overview", detail: "Werkruimten", target: "overview" },
        { icon: "󰍛", label: "Systeemmonitor", detail: "Open btop", target: "btop" },
        { icon: "󰄀", label: "Klembord", detail: "Doorzoek recente items", target: "clipboard" },
        { icon: "󰖯", label: "Vensters", detail: "Wissel naar een open app · Super + W", target: "windows" },
        { icon: "󰂚", label: "Meldingen", detail: "Inbox en niet storen", target: "notifications" },
        { icon: "󰌾", label: "Vergrendelen", detail: "Huidige sessie", target: "lock" }
    ]

    // --- Voorvoegsels, zoals Caelestia en DMS ---------------------------------
    // Het eerste teken kiest een modus; de rest is de zoekterm.
    readonly property var prefixModes: [
        { key: "=", icon: "󰃬", label: "rekenen" },
        { key: ">", icon: "󰆍", label: "commando" },
        { key: ":", icon: "󰞅", label: "emoji" },
        { key: "/", icon: "󰒓", label: "instelling" },
        { key: "?", icon: "󰖟", label: "web" },
        { key: "@", icon: "󰖯", label: "venster" }
    ]
    readonly property string prefix: {
        let c = String(query || "").charAt(0);
        return c !== "" && "=>:/?@".indexOf(c) !== -1 ? c : "";
    }
    readonly property string term: prefix !== "" ? String(query).substring(1).trim() : ""
    property var emojiResults: []
    property var windowResults: []

    readonly property var prefixResults: {
        let t = term;
        if (prefix === "=") {
            let v = root.calc(t);
            if (t === "") return [{ icon: "󰃬", label: "Typ een som", detail: "Bijv. 12*(3+4) of 2^10", kind: "none" }];
            if (v === "") return [{ icon: "󰃬", label: "Geen geldige som", detail: t, kind: "none" }];
            return [{ icon: "󰃬", label: "= " + v, detail: "Enter kopieert de uitkomst", kind: "copy", value: v }];
        }
        if (prefix === ">") {
            if (t === "") return [{ icon: "󰆍", label: "Typ een commando", detail: "Bijv. > htop", kind: "none" }];
            return [
                { icon: "󰆍", label: t, detail: "Uitvoeren in een terminal", kind: "term", value: t },
                { icon: "󰐊", label: t, detail: "Op de achtergrond uitvoeren", kind: "run", value: t }
            ];
        }
        if (prefix === ":") {
            if (t === "") {
                let recent = (root.recentEmoji || []).map(e => ({ icon: e.char, label: e.name, detail: "Laatst gebruikt  ·  Enter kopieert", kind: "copy", value: e.char, emoji: true }));
                return recent.length > 0 ? recent : [{ icon: "󰞅", label: "Typ een woord", detail: "Bijv. :hart of :rocket", kind: "none" }];
            }
            return emojiResults.map(e => ({ icon: e.char, label: e.name, detail: "Enter kopieert", kind: "copy", value: e.char, emoji: true }));
        }
        if (prefix === "/") {
            let hits = t === "" ? SettingIndex.entries.slice(0, 10) : SettingIndex.search(t, 10);
            return hits.map(e => ({ icon: "󰒓", label: e.label, detail: e.where, kind: "setting", value: SettingIndex.deepLink(e) }));
        }
        if (prefix === "?") {
            if (t === "") return [{ icon: "󰖟", label: "Typ een zoekterm", detail: "Bijv. ?hyprland gestures", kind: "none" }];
            let q = encodeURIComponent(t);
            return [
                { icon: "󰖟", label: "Zoek op het web: " + t, detail: "DuckDuckGo", kind: "url", value: "https://duckduckgo.com/?q=" + q },
                { icon: "󰣇", label: "Zoek in de Arch Wiki: " + t, detail: "wiki.archlinux.org", kind: "url", value: "https://wiki.archlinux.org/index.php?search=" + q },
                { icon: "󰖬", label: "Zoek op Wikipedia: " + t, detail: "nl.wikipedia.org", kind: "url", value: "https://nl.wikipedia.org/w/index.php?search=" + q }
            ];
        }
        if (prefix === "@") {
            let n = t.toLowerCase();
            return windowResults
                .filter(w => n === "" || (String(w.title) + " " + String(w.className)).toLowerCase().indexOf(n) !== -1)
                .map(w => ({ icon: "󰖯", label: String(w.title), detail: String(w.className) + " · werkruimte " + w.workspace,
                             kind: "window", value: String(w.address), workspace: String(w.workspace) }));
        }
        return [];
    }
    onPrefixChanged: if (prefix === "@" && !windowProc.running) windowProc.running = true
    onTermChanged: if (prefix === ":") emojiDebounce.restart()

    // Kleine rekenmachine zonder eval: + - * / % ^ en haakjes.
    function calc(text) {
        let src = String(text || "").replace(/,/g, ".").replace(/×/g, "*").replace(/÷/g, "/").replace(/\s+/g, "");
        if (src === "" || !/^[0-9.+\-*\/%^()]+$/.test(src)) return "";
        let pos = 0;
        function peek() { return src.charAt(pos); }
        function number() {
            let start = pos;
            while (pos < src.length && /[0-9.]/.test(src.charAt(pos))) pos++;
            if (start === pos) throw "getal";
            return parseFloat(src.substring(start, pos));
        }
        function factor() {
            if (peek() === "-") { pos++; return -factor(); }
            if (peek() === "+") { pos++; return factor(); }
            let v;
            if (peek() === "(") {
                pos++;
                v = expr();
                if (peek() !== ")") throw "haakje";
                pos++;
            } else {
                v = number();
            }
            if (peek() === "^") { pos++; v = Math.pow(v, factor()); }
            return v;
        }
        function termP() {
            let v = factor();
            while (peek() === "*" || peek() === "/" || peek() === "%") {
                let op = src.charAt(pos++);
                let r = factor();
                v = op === "*" ? v * r : (op === "/" ? v / r : v % r);
            }
            return v;
        }
        function expr() {
            let v = termP();
            while (peek() === "+" || peek() === "-") {
                let op = src.charAt(pos++);
                let r = termP();
                v = op === "+" ? v + r : v - r;
            }
            return v;
        }
        try {
            let v = expr();
            if (pos !== src.length || !isFinite(v)) return "";
            return String(Math.round(v * 1e10) / 1e10);
        } catch (e) {
            return "";
        }
    }

    function runPrefixResult(item) {
        if (!item || item.kind === "none") return;
        if (item.kind === "copy") {
            Quickshell.execDetached(["wl-copy", String(item.value)]);
            Quickshell.execDetached(["notify-send", "-a", "Kingstra", "Gekopieerd", String(item.value)]);
        } else if (item.kind === "term") {
            Quickshell.execDetached(["kitty", "--hold", "bash", "-lc", String(item.value)]);
        } else if (item.kind === "run") {
            Quickshell.execDetached(["bash", "-lc", "setsid bash -lc \"$1\" >/dev/null 2>&1 &", "bash", String(item.value)]);
        } else if (item.kind === "setting") {
            Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/hypr/scripts/qs_manager.sh", "open", "settings", String(item.value)]);
        } else if (item.kind === "url") {
            Quickshell.execDetached(["xdg-open", String(item.value)]);
        } else if (item.kind === "window") {
            Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/quickshell/shellsurface/window-switcher.sh",
                "focus", String(item.value), String(item.workspace)]);
        }
        if (item.kind !== "setting") closePanel();
    }

    FileView {
        id: recentFile
        path: Quickshell.env("HOME") + "/.local/state/kingstra/launcher-recent.json"
        printErrors: false
        onLoaded: {
            try {
                let data = JSON.parse(text()) || ({});
                root.recentItems = Array.isArray(data.items) ? data.items.slice(0, root.maxRecentItems) : [];
                root.recentEmoji = Array.isArray(data.emoji) ? data.emoji.slice(0, root.maxRecentEmoji) : [];
            } catch (e) {}
        }
    }

    function rememberResult(result) {
        if (!result) return;
        let entry = null;
        if (result.kind === "menu") entry = { kind: "menu", label: String(result.label), detail: String(result.detail) };
        else if (result.kind === "setting") entry = { kind: "setting", label: String(result.label), detail: String(result.detail), value: String(result.value) };
        if (entry) {
            let items = (root.recentItems || []).filter(i => !(i.kind === entry.kind && i.label === entry.label));
            items.unshift(entry);
            root.recentItems = items.slice(0, root.maxRecentItems);
        } else if (result.emoji) {
            let list = (root.recentEmoji || []).filter(e => e.char !== result.value);
            list.unshift({ char: String(result.value), name: String(result.label) });
            root.recentEmoji = list.slice(0, root.maxRecentEmoji);
        } else {
            return;
        }
        recentFile.setText(JSON.stringify({ items: root.recentItems, emoji: root.recentEmoji }) + "\n");
    }

    // Een bewaarde menuactie zoeken in de huidige menuboom: zo werkt hij ook
    // als het commando erachter sindsdien veranderd is.
    readonly property var recentResults: {
        let out = [];
        let items = root.recentItems || [];
        for (let i = 0; i < items.length; i++) {
            let r = items[i];
            if (r.kind === "menu") {
                let hit = menuActions.find(a => a.item.label === r.label
                    && ((a.path !== "" ? a.path : "Menu") + (a.item.hint ? "  ·  " + a.item.hint : "")) === r.detail);
                if (hit) out.push({ kind: "menu", icon: hit.item.icon, label: hit.item.label,
                                    detail: "Recent  ·  " + r.detail, item: hit.item });
            } else if (r.kind === "setting") {
                out.push({ kind: "setting", icon: "󰒓", label: r.label, detail: "Recent  ·  " + String(r.detail).replace(/^Recent  ·  /, ""), value: r.value });
            }
        }
        return out;
    }

    function activateResult(result) {
        if (!result) return;
        rememberResult(result);
        if (result.kind === "app") launch(result.app);
        else if (result.kind === "action") runQuickAction(result.action);
        else if (result.kind === "menu") {
            Quickshell.execDetached(result.item.cmd);
            if (!result.item.panel) closePanel();
        }
        else if (result.kind === "mode") {
            helpOpen = false;
            searchInput.text = result.value;
            searchInput.forceActiveFocus();
        } else runPrefixResult(result);
    }

    function activateSelected() {
        activateResult(results[selectedIndex]);
    }

    function toggleHelp() {
        helpOpen = !helpOpen;
        selectedIndex = 0;
        pointerLive = false;
        searchInput.forceActiveFocus();
    }

    Timer {
        id: emojiDebounce
        interval: 140
        onTriggered: {
            if (root.prefix !== ":" || root.term === "") { root.emojiResults = []; return; }
            emojiProc.command = ["python3", Quickshell.env("HOME") + "/.config/quickshell/shellsurface/emoji-search.py", root.term];
            emojiProc.running = true;
        }
    }

    Process {
        id: emojiProc
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.emojiResults = JSON.parse(this.text); } catch (e) { root.emojiResults = []; }
            }
        }
    }

    // Starttekst: launcher-open.sh schrijft hem vlak voor het openen, zodat
    // bijvoorbeeld Super+. meteen in de emoji-stand begint.
    Process {
        id: seedProc
        running: true
        command: ["sh", "-c", "f=/tmp/kingstra-launcher-seed; [ -f \"$f\" ] && [ $(( $(date +%s) - $(stat -c %Y \"$f\") )) -le 3 ] && cat \"$f\"; rm -f \"$f\""]
        stdout: StdioCollector {
            onStreamFinished: {
                let seed = String(this.text || "").replace(/\n$/, "");
                if (seed !== "") {
                    searchInput.text = seed;
                    searchInput.cursorPosition = seed.length;
                }
            }
        }
    }

    Process {
        id: windowProc
        command: ["bash", Quickshell.env("HOME") + "/.config/quickshell/shellsurface/window-switcher.sh", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.windowResults = JSON.parse(this.text); } catch (e) { root.windowResults = []; }
            }
        }
    }

    readonly property color rowHover: Qt.rgba(mocha.text.r, mocha.text.g, mocha.text.b, 0.05)
    readonly property color rowActive: Qt.rgba(mocha.primary.r, mocha.primary.g, mocha.primary.b, 0.14)
    readonly property int controlCornerRadius: Math.max(6, Math.min(12, ThemeConfig.styleWidgetRadius))
    readonly property int rowCornerRadius: Math.max(4, Math.min(10, ThemeConfig.styleWidgetRadius))

    readonly property var filtered: {
        let q = root.normalizeSearch(query);
        if (q === "") return root.sortedApps(allApps);
        let scored = [];
        for (let i = 0; i < allApps.length; i++) {
            let a = allApps[i];
            let score = root.appScore(a, q);
            if (score > 0) scored.push({ app: a, score: score });
        }
        scored.sort((a, b) => {
            if (a.score !== b.score) return b.score - a.score;
            return root.compareApps(a.app, b.app);
        });
        return scored.map(r => r.app);
    }

    // Actions are first-class launcher results rather than static decoration.
    // This makes non-desktop tools such as btop discoverable through typing.
    readonly property var filteredActions: {
        let q = root.normalizeSearch(query);
        if (q === "") return [];
        let scored = [];
        for (let i = 0; i < quickActions.length; i++) {
            let action = quickActions[i];
            let score = Math.max(
                root.fieldScore(action.label, q, 5200),
                root.fieldScore(action.detail, q, 3000),
                root.fieldScore(action.target, q, 2800)
            );
            if (score > 0) scored.push({ action: action, score: score });
        }
        scored.sort((a, b) => b.score - a.score || String(a.action.label).localeCompare(String(b.action.label)));
        return scored.map(result => result.action);
    }

    // --- Alles-zoeken: zonder voorvoegsel ook acties, vensters en instellingen --
    // Acties komen uit dezelfde boom als het toetsenbordmenu, met de sneltoets
    // erbij, zodat je de toetsen leert terwijl je zoekt.
    readonly property var menuActions: MenuTree.flatten(MenuTree.build(Quickshell.env("HOME"),
        Quickshell.env("HOME") + "/.config/hypr/scripts")).filter(a => a.item.label !== "Apps")

    readonly property var filteredMenu: {
        let q = root.normalizeSearch(query);
        if (q.length < 2) return [];
        let taken = {};
        for (let i = 0; i < filteredActions.length; i++) taken[String(filteredActions[i].label).toLowerCase()] = true;
        let scored = [];
        for (let i = 0; i < menuActions.length; i++) {
            let a = menuActions[i];
            if (taken[String(a.item.label).toLowerCase()]) continue;
            let score = Math.max(root.fieldScore(a.item.label, q, 5000), root.fieldScore(a.path, q, 2400));
            if (score > 0) scored.push({ entry: a, score: score });
        }
        scored.sort((x, y) => y.score - x.score || String(x.entry.item.label).localeCompare(String(y.entry.item.label)));
        return scored.slice(0, 5).map(r => ({ kind: "menu", icon: r.entry.item.icon,
            label: r.entry.item.label,
            detail: (r.entry.path !== "" ? r.entry.path : "Menu") + (r.entry.item.hint ? "  ·  " + r.entry.item.hint : ""),
            item: r.entry.item }));
    }

    readonly property var filteredSettings: {
        let q = String(query || "").trim();
        if (q.length < 3) return [];
        return SettingIndex.search(q, 3).map(e => ({ kind: "setting", icon: "󰒓", label: e.label,
            detail: "Instelling  ·  " + e.where, value: SettingIndex.deepLink(e) }));
    }

    readonly property var filteredWindows: {
        let q = root.normalizeSearch(query);
        if (q.length < 2) return [];
        return windowResults
            .filter(w => root.normalizeSearch(String(w.title) + " " + String(w.className)).indexOf(q) !== -1)
            .slice(0, 3)
            .map(w => ({ icon: "󰖯", label: String(w.title), detail: "Open venster  ·  " + String(w.className) + " · werkruimte " + w.workspace,
                         kind: "window", value: String(w.address), workspace: String(w.workspace) }));
    }

    // Een som zonder '=' ervoor rekent ook meteen.
    readonly property var inlineCalc: {
        let q = String(query || "").trim();
        if (!/[0-9]/.test(q) || !/[+\-*\/%^×÷]/.test(q) || !/^[0-9.,+\-*\/%^()×÷\s]+$/.test(q)) return [];
        let v = root.calc(q);
        return v === "" ? [] : [{ icon: "󰃬", label: "= " + v, detail: "Enter kopieert de uitkomst", kind: "copy", value: v }];
    }

    onQueryChanged: if (prefix === "" && String(query).trim().length === 2 && !windowProc.running) windowProc.running = true

    // Geeft elk resultaat een groepnaam mee voor de kopjes in de lijst.
    function inGroup(list, group) {
        return list.map(r => Object.assign({}, r, { group: group }));
    }

    // Wat de launcher bij gewoon typen laat zien (Instellingen › Modules › Launcher).
    readonly property bool showRecent: ShellModules.opt("launcher", "recent", true)
    readonly property bool showCalc: ShellModules.opt("launcher", "rekenen", true)
    readonly property bool showActions: ShellModules.opt("launcher", "acties", true)
    readonly property bool showWindows: ShellModules.opt("launcher", "vensters", true)
    readonly property bool showSettings: ShellModules.opt("launcher", "instellingen", true)

    readonly property var results: {
        if (helpOpen) {
            return inGroup(prefixModes.map(mode => ({kind: "mode", icon: mode.icon,
                label: mode.label.charAt(0).toUpperCase() + mode.label.slice(1),
                detail: "Begin met " + mode.key, value: mode.key})), "Voorvoegsels")
                .concat(inGroup(quickActions.map(action => ({kind: "action", icon: action.icon,
                    label: action.label, detail: action.detail, action: action})), "Snelle acties"));
        }
        if (prefix !== "") return prefixResults;
        let apps = filtered.map(app => ({kind: "app", label: app.name, app: app}));
        if (query.trim() === "") return inGroup(showRecent ? recentResults : [], "Recent").concat(inGroup(apps, "Apps"));
        let actions = filteredActions.map(action => ({kind: "action", icon: action.icon,
                label: action.label, detail: action.detail, action: action}));
        return inGroup(showCalc ? inlineCalc : [], "Rekenen")
            .concat(inGroup(apps.slice(0, 8), "Apps"))
            .concat(inGroup(showActions ? actions.concat(filteredMenu) : [], "Acties"))
            .concat(inGroup(showWindows ? filteredWindows : [], "Open vensters"))
            .concat(inGroup(showSettings ? filteredSettings : [], "Instellingen"))
            .concat(inGroup(apps.slice(8), "Meer apps"));
    }

    // --- Gevonden letters oplichten ---------------------------------------------
    // Eerst het hele zoekwoord als stuk tekst, dan elk woord apart, en anders
    // de losse letters op volgorde (zoals de fuzzy-score ze ook vindt).
    readonly property string highlightNeedle: prefix === "" ? String(query || "").trim()
        : (prefix === "@" || prefix === "/" ? term : "")

    function escapeStyled(text) {
        return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
    }

    function matchMarks(label, needle) {
        let low = String(label).toLowerCase();
        let n = String(needle || "").toLowerCase().trim();
        let marks = [];
        for (let i = 0; i < low.length; i++) marks.push(false);
        if (n === "" || low === "") return marks;
        let at = low.indexOf(n);
        if (at >= 0) {
            for (let i = at; i < at + n.length; i++) marks[i] = true;
            return marks;
        }
        let words = n.split(/\s+/);
        let allWords = true;
        for (let w = 0; w < words.length && allWords; w++) {
            let word = words[w];
            let pos = -1;
            for (let from = low.indexOf(word); from >= 0; from = low.indexOf(word, from + 1)) {
                if (from === 0 || !/[a-z0-9]/.test(low.charAt(from - 1))) { pos = from; break; }
                if (pos < 0) pos = from;
            }
            if (pos < 0) allWords = false;
            else for (let i = pos; i < pos + word.length; i++) marks[i] = true;
        }
        if (allWords) return marks;
        for (let i = 0; i < marks.length; i++) marks[i] = false;
        let letters = n.replace(/\s+/g, "");
        let qi = 0;
        for (let i = 0; i < low.length && qi < letters.length; i++) {
            if (low.charAt(i) === letters.charAt(qi)) { marks[i] = true; qi++; }
        }
        if (qi < letters.length) for (let i = 0; i < marks.length; i++) marks[i] = false;
        return marks;
    }

    function highlightLabel(label) {
        let s = String(label || "");
        let marks = matchMarks(s, highlightNeedle);
        let open = "<font color=\"" + String(mocha.primary) + "\"><b>";
        let out = "";
        let inMark = false;
        for (let i = 0; i < s.length; i++) {
            if (marks[i] && !inMark) { out += open; inMark = true; }
            if (!marks[i] && inMark) { out += "</b></font>"; inMark = false; }
            out += escapeStyled(s.charAt(i));
        }
        if (inMark) out += "</b></font>";
        return out;
    }

    function resultKey(result) {
        if (!result) return "";
        if (result.kind === "app") return "app:" + result.app.id;
        if (result.kind === "action") return "action:" + result.action.target + ":" + (result.action.page || "");
        if (result.kind === "menu") return "menu:" + result.label + ":" + result.detail;
        return result.kind + ":" + String(result.value || result.label || "");
    }

    function selectIndex(index) {
        selectedIndex = index;
        selectedResultKey = resultKey(results[index]);
    }

    onResultsChanged: {
        // Een poll of gewijzigde gebruiksvolgorde is geen nieuwe zoekopdracht.
        // Bewaar de app/actie zelf, ook als die naar een andere rij verschuift.
        let context = JSON.stringify([query, helpOpen]);
        let next = context === selectionContext && selectedResultKey !== ""
            ? results.findIndex(result => resultKey(result) === selectedResultKey) : 0;
        selectionContext = context;
        selectIndex(Math.max(0, next));
        pointerLive = false;
    }

    function normalizeSearch(value) {
        return String(value || "")
            .toLowerCase()
            .replace(/[^a-z0-9]+/g, " ")
            .trim()
            .replace(/\s+/g, " ");
    }

    function initials(value) {
        let text = normalizeSearch(value);
        if (text === "") return "";
        return text.split(" ").map(w => w.charAt(0)).join("");
    }

    function wordStartsWith(value, q) {
        let words = normalizeSearch(value).split(" ");
        for (let i = 0; i < words.length; i++) {
            if (words[i].indexOf(q) === 0) return true;
        }
        return false;
    }

    function subsequenceScore(value, q, base) {
        let text = normalizeSearch(value);
        if (text === "" || q === "") return 0;
        let qi = 0;
        let first = -1;
        let last = -1;
        let bonus = 0;
        let consecutive = 0;
        for (let i = 0; i < text.length && qi < q.length; i++) {
            if (text.charAt(i) !== q.charAt(qi)) continue;
            if (first < 0) first = i;
            if (i === 0 || text.charAt(i - 1) === " ") bonus += 80;
            if (last >= 0 && i === last + 1) {
                consecutive += 1;
                bonus += 16;
            }
            last = i;
            qi += 1;
        }
        if (qi !== q.length) return 0;
        let span = Math.max(1, last - first + 1);
        return base + bonus + consecutive * 8 - first * 10 - span * 5 - text.length;
    }

    function fieldScore(value, q, base) {
        let text = normalizeSearch(value);
        if (text === "") return 0;
        let acro = initials(text);
        if (text === q) return base + 5000;
        if (text.indexOf(q) === 0) return base + 4200 - text.length;
        if (wordStartsWith(text, q)) return base + 3600 - text.length;
        if (acro === q) return base + 3900 - text.length;
        if (acro.indexOf(q) === 0) return base + 3400 - text.length;
        if (text.indexOf(q) !== -1) return base + 2500 - text.indexOf(q) * 4 - text.length;
        return subsequenceScore(text, q, base + 1200);
    }

    function appScore(app, q) {
        return Math.max(
            fieldScore(app.name, q, 5000),
            fieldScore(app.genericName, q, 3600),
            fieldScore(app.startupClass, q, 3400),
            fieldScore(app.id, q, 3300),
            fieldScore(app.execString || app.exec, q, 3200),
            fieldScore(app.keywords, q, 2600),
            fieldScore(app.comment, q, 2200),
            fieldScore(app.categories, q, 1400)
        );
    }

    function launchCount(app) {
        if (!app || !app.id || !usageCounts) return 0;
        let count = usageCounts[app.id];
        return count === undefined ? 0 : Number(count);
    }

    function pinIndex(app) {
        if (!app || !app.id || !pinnedIds) return -1;
        return pinnedIds.indexOf(app.id);
    }

    function isPinned(app) {
        return pinIndex(app) >= 0;
    }

    function compareApps(a, b) {
        let ap = pinIndex(a);
        let bp = pinIndex(b);
        if (ap !== bp) {
            if (ap < 0) return 1;
            if (bp < 0) return -1;
            return ap - bp;
        }

        let ac = launchCount(a);
        let bc = launchCount(b);
        if (ac !== bc) return bc - ac;

        let at = Number((a && a.id && lastLaunchTimes[a.id]) || 0);
        let bt = Number((b && b.id && lastLaunchTimes[b.id]) || 0);
        if (at !== bt) return bt - at;

        return String(a.name || "").localeCompare(String(b.name || ""));
    }

    function sortedApps(apps) {
        let out = apps.slice();
        out.sort((a, b) => root.compareApps(a, b));
        return out;
    }

    function applyLauncherState(data) {
        if (!data || typeof data !== "object") return;
        let counts = data.counts && typeof data.counts === "object" ? data.counts : ({});
        let launches = data.lastLaunched && typeof data.lastLaunched === "object" ? data.lastLaunched : ({});
        let pins = Array.isArray(data.pins) ? data.pins.slice(0, maxPinnedApps) : [];
        // Nieuwe JS-objecten uit dezelfde JSON mogen de lijst niet verversen.
        if (JSON.stringify(usageCounts) !== JSON.stringify(counts)) usageCounts = counts;
        if (JSON.stringify(lastLaunchTimes) !== JSON.stringify(launches)) lastLaunchTimes = launches;
        if (JSON.stringify(pinnedIds) !== JSON.stringify(pins)) pinnedIds = pins;
    }

    function applyLauncherStateJson(text) {
        try {
            applyLauncherState(JSON.parse(String(text || "{}")));
        } catch (e) {} // Behoud de laatste geldige gegevens bij een mislukte read.
    }

    Process {
        id: scanProc
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/shellsurface/list-apps.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.allApps = JSON.parse(this.text);
                } catch (e) {
                    root.allApps = [];
                }
            }
        }
    }

    Process {
        id: stateLoadProc
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/shellsurface/launcher-state.py", "get"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.applyLauncherStateJson(this.text)
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: if (!stateLoadProc.running) stateLoadProc.running = true
    }

    function closePanel() {
        Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/hypr/scripts/qs_manager.sh", "close"]);
    }

    function updateState(action, app) {
        if (!app || !app.id) return;
        let counts = Object.assign({}, usageCounts || {});
        let launches = Object.assign({}, lastLaunchTimes || {});
        let pins = pinnedIds ? pinnedIds.slice(0, maxPinnedApps) : [];
        if (action === "launch") {
            counts[app.id] = Number(counts[app.id] || 0) + 1;
            launches[app.id] = Math.round(Date.now() / 1000);
        } else if (action === "pin") {
            if (pins.indexOf(app.id) < 0 && pins.length < maxPinnedApps)
                pins.push(app.id);
        } else if (action === "unpin") {
            let idx = pins.indexOf(app.id);
            if (idx >= 0) pins.splice(idx, 1);
        }
        usageCounts = counts;
        lastLaunchTimes = launches;
        pinnedIds = pins;
        Quickshell.execDetached([
            "python3",
            Quickshell.env("HOME") + "/.config/quickshell/shellsurface/launcher-state.py",
            action,
            app.id
        ]);
    }

    function togglePin(app) {
        if (!app || !app.id) return;
        if (isPinned(app)) {
            updateState("unpin", app);
            return;
        }
        if (pinnedIds.length >= maxPinnedApps) return;
        updateState("pin", app);
    }

    function launch(app) {
        if (!app) return;
        updateState("launch", app);
        let cmd = app.terminal ? ("kitty -e " + app.exec) : app.exec;
        Quickshell.execDetached(["bash", "-lc", "setsid " + cmd + " >/dev/null 2>&1 &"]);
        closePanel();
    }

    function runQuickAction(action) {
        if (!action) return;
        if (action.target === "overview") {
            Quickshell.execDetached([
                "bash",
                Quickshell.env("HOME") + "/.config/hypr/scripts/overview-toggle.sh"
            ]);
        } else if (action.target === "btop") {
            Quickshell.execDetached(["kitty", "--title", "btop — Kingstra", "bash", "-lc", "exec btop"]);
        } else if (action.target === "lock") {
            Quickshell.execDetached(["loginctl", "lock-session"]);
        } else {
            Quickshell.execDetached([
                "bash",
                Quickshell.env("HOME") + "/.config/hypr/scripts/qs_manager.sh",
                action.target === "settings" ? "open" : "toggle",
                action.target,
                action.page || ""
            ]);
        }
        closePanel();
    }

    function move(delta) {
        let n = results.length;
        if (n === 0) return;
        pointerLive = false;
        selectIndex((selectedIndex + delta + n) % n);
        appList.positionViewAtIndex(selectedIndex, ListView.Contain);
    }

    Keys.onEscapePressed: event => {
        if (root.helpOpen) root.toggleHelp();
        else root.closePanel();
        event.accepted = true;
    }
    Keys.onDownPressed: event => { root.move(1); event.accepted = true; }
    Keys.onUpPressed: event => { root.move(-1); event.accepted = true; }
    Keys.onReturnPressed: event => { root.activateSelected(); event.accepted = true; }
    Keys.onEnterPressed: event => { root.activateSelected(); event.accepted = true; }

    Shortcut { sequence: "F1"; onActivated: root.toggleHelp() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            radius: root.controlCornerRadius
            color: mocha.shellRaisedFill

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 8
                spacing: 10

                Text {
                    text: "󰍉"
                    font.family: ThemeConfig.iconFont
                    font.pixelSize: 17
                    color: mocha.subtext0
                }
                TextInput {
                    id: searchInput
                    Layout.fillWidth: true
                    focus: true
                    color: mocha.text
                    font.family: ThemeConfig.uiFont
                    font.pixelSize: 15
                    selectByMouse: true
                    selectionColor: Qt.rgba(mocha.primary.r, mocha.primary.g, mocha.primary.b, 0.25)
                    // Zoals in een terminal: Ctrl+W woord weg, Ctrl+U alles
                    // voor de cursor weg, Ctrl+A en Ctrl+E naar begin en eind.
                    Keys.onPressed: event => {
                        if (!(event.modifiers & Qt.ControlModifier) || (event.modifiers & (Qt.AltModifier | Qt.ShiftModifier))) return;
                        let pos = searchInput.cursorPosition;
                        if (event.key === Qt.Key_W) {
                            let before = searchInput.text.slice(0, pos).replace(/\s+$/, "");
                            let start = before.search(/\S+$/);
                            if (start < 0) start = before.length;
                            searchInput.remove(start, pos);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_U) {
                            searchInput.remove(0, pos);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_A) {
                            searchInput.cursorPosition = 0;
                            event.accepted = true;
                        } else if (event.key === Qt.Key_E) {
                            searchInput.cursorPosition = searchInput.text.length;
                            event.accepted = true;
                        }
                    }
                    onTextChanged: {
                        root.helpOpen = false;
                        root.query = text;
                    }
                    Component.onCompleted: forceActiveFocus()
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: searchInput.text === ""
                        text: "Zoek apps, acties, vensters, instellingen…"
                        font: searchInput.font
                        color: mocha.subtext0
                    }
                }
                Rectangle {
                    id: helpButton
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 6
                    color: helpMouse.containsMouse || root.helpOpen ? mocha.shellHoverFill : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: root.helpOpen ? "󰅖" : "󰋗"
                        font.family: ThemeConfig.iconFont
                        font.pixelSize: 16
                        color: mocha.subtext0
                    }
                    ToolTip.visible: helpMouse.containsMouse
                    ToolTip.text: "Meer mogelijkheden · F1"
                    ToolTip.delay: 600
                    MouseArea {
                        id: helpMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggleHelp()
                    }
                }
            }
        }

        ListView {
            id: appList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: root.results
            spacing: 2
            currentIndex: root.selectedIndex
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: false

            Text {
                anchors.centerIn: parent
                visible: appList.count === 0
                text: "Geen resultaten"
                font.family: ThemeConfig.uiFont
                font.pixelSize: 14
                color: mocha.subtext0
            }

            delegate: Item {
                id: row
                required property int index
                required property var modelData
                readonly property bool current: index === root.selectedIndex
                readonly property bool isApp: modelData.kind === "app"
                readonly property bool selectable: modelData.kind !== "none"
                readonly property string groupTitle: root.groupTitleAt(index)
                readonly property int headerHeight: groupTitle !== "" ? root.groupHeaderHeight : 0
                readonly property bool marked: root.highlightNeedle !== "" && selectable && !modelData.emoji
                width: appList.width
                height: 44 + headerHeight

                // Groepkopje boven de eerste rij van een groep.
                Text {
                    x: 10
                    width: parent.width - 20
                    height: row.headerHeight
                    visible: row.headerHeight > 0
                    verticalAlignment: Text.AlignBottom
                    bottomPadding: 4
                    text: row.groupTitle
                    elide: Text.ElideRight
                    font.family: ThemeConfig.uiFont
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    font.letterSpacing: 0.4
                    color: mocha.subtext0
                }

                Rectangle {
                id: rowBg
                y: row.headerHeight
                width: parent.width
                height: 44
                radius: root.rowCornerRadius
                color: row.current && row.selectable ? root.rowActive : (rowMouse.containsMouse && row.selectable ? root.rowHover : "transparent")
                Behavior on color { ColorAnimation { duration: ThemeConfig.durationToken("fast") } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 8
                    spacing: 12
                    z: 1

                    Item {
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 24
                        Image {
                            id: appIcon
                            anchors.fill: parent
                            source: row.isApp && row.modelData.app.icon ? Quickshell.iconPath(row.modelData.app.icon, true) : ""
                            visible: row.isApp && status === Image.Ready
                            sourceSize.width: 24
                            sourceSize.height: 24
                            smooth: true
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: !appIcon.visible
                            text: row.modelData.icon || "󰄋"
                            font.family: row.modelData.emoji ? ThemeConfig.textFont : ThemeConfig.iconFont
                            font.pixelSize: row.modelData.emoji ? 21 : 17
                            color: mocha.subtext0
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            Layout.fillWidth: true
                            text: row.marked ? root.highlightLabel(row.modelData.label) : row.modelData.label
                            textFormat: row.marked ? Text.StyledText : Text.PlainText
                            elide: Text.ElideRight
                            font.family: ThemeConfig.uiFont
                            font.pixelSize: 14
                            font.weight: row.current ? Font.Medium : Font.Normal
                            color: row.selectable ? mocha.text : mocha.subtext0
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: !row.isApp && text !== ""
                            text: row.modelData.detail || ""
                            elide: Text.ElideRight
                            font.family: ThemeConfig.uiFont
                            font.pixelSize: 11
                            color: mocha.subtext0
                        }
                    }
                    Rectangle {
                        id: pinButton
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        visible: row.isApp
                        readonly property bool pinned: row.isApp && root.isPinned(row.modelData.app)
                        opacity: pinned || rowMouse.containsMouse || pinMouse.containsMouse ? 1 : 0
                        radius: 6
                        color: pinMouse.containsMouse ? mocha.shellHoverFill : "transparent"
                        ToolTip.visible: pinMouse.containsMouse
                        ToolTip.text: pinned ? "Losmaken" : "Vastzetten"
                        ToolTip.delay: 600
                        Text {
                            anchors.centerIn: parent
                            text: pinButton.pinned ? "󰓎" : "󰐃"
                            font.family: ThemeConfig.iconFont
                            font.pixelSize: 13
                            color: pinButton.pinned ? mocha.primary : mocha.subtext0
                        }
                        MouseArea {
                            id: pinMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.togglePin(row.modelData.app)
                        }
                    }
                }
                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    z: 0
                    hoverEnabled: true
                    cursorShape: row.selectable ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onPositionChanged: mouse => {
                        // Scènecoördinaten blijven gelijk als het paneel tijdens
                        // openen of zoeken onder een stilstaande muis beweegt.
                        let p = mapToItem(null, mouse.x, mouse.y);
                        if (root.notePointer(p.x, p.y)) root.selectIndex(row.index);
                    }
                    onEntered: if (root.pointerLive) root.selectIndex(row.index)
                    onClicked: root.activateResult(row.modelData)
                }
                }
            }
        }
    }
}
