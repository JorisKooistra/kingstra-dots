pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// ShellModules: de onderdelen van de shell, elk los aan/uit en met eigen
// instellingen. Opzet zoals Cykler: één lijst, één bestand, en in
// Instellingen › Modules per onderdeel een eigen pagina.
//
// `list` hieronder is de enige plek waar een module bestaat:
//   id       vaste naam (ook voor `kingstra module <id> aan|uit`)
//   group    kopje in Instellingen › Modules
//   page     instellingenpagina in settings/modules/ ("" = alleen aan/uit)
//   toggle   false = altijd aan, de pagina heeft alleen instellingen
//   standaard  aan of uit zolang je niets kiest
//
// Keuzes staan buiten de repo in ~/.local/state/kingstra/modules.json:
//   { "eiland": { "aan": true }, "launcher": { "aan": true, "rekenen": false } }
// Een oude regel als "lichtvlek": false (eerste versie) telt als aan/uit.
// Wat er niet in staat volgt de standaard, dus er verandert niets tot je
// zelf iets kiest.
//
// De shell laadt of toont een module alleen als ShellModules.on("<id>") waar
// is. Sommige modules bewaren hun instellingen al jaren in een eigen bestand
// (eiland, bureaublad, spiekbriefje); hun pagina schrijft dat bestand.
Item {
    id: root

    readonly property var groups: [
        { id: "balk", title: "Balk en panelen", hint: "Wat er rond de randen van je scherm zit en wat daaruit opengaat." },
        { id: "bureaublad", title: "Bureaublad", hint: "Wat er op de wallpaper en tussen je vensters verschijnt." },
        { id: "schermen", title: "Schermvullend", hint: "Wat over het hele scherm opengaat: overzicht, Sfeer, wallpaperkiezer en het slot." }
    ]

    readonly property var list: [
        { id: "zijbalk", group: "balk", glyph: "󰕮", title: "Zijbalk",
          hint: "De rail met werkruimtes, klok en knoppen.", page: "RailModule.qml", toggle: false, standaard: true },
        { id: "statusstrook", group: "balk", glyph: "󰍜", title: "Statusstrook",
          hint: "De smalle balk boven of onder met klok, tray en eiland.", page: "StatusStripModule.qml", standaard: true },
        { id: "launcher", group: "balk", glyph: "󰍉", title: "Launcher",
          hint: "Apps, acties, vensters en instellingen zoeken (Super+Ctrl+Enter).", page: "LauncherModule.qml", standaard: true },
        { id: "eiland", group: "balk", glyph: "󰍡", title: "Eiland",
          hint: "Volume, meldingen, muziek en bevestigingen onder het midden van de balk.", page: "IslandModule.qml", standaard: true },
        { id: "meldingen", group: "balk", glyph: "󰂚", title: "Meldingen-popups",
          hint: "Kaartjes voor nieuwe meldingen naast de zijbalk, als het eiland ze niet toont.", page: "NotificationsModule.qml", standaard: true },
        { id: "controlecentrum", group: "balk", glyph: "󰒓", title: "Controlecentrum",
          hint: "Snelle instellingen die bovenaan uit de balk komen.", page: "", standaard: true },
        { id: "dock", group: "balk", glyph: "󰞒", title: "Dock",
          hint: "Appbalk onderaan op werkruimtes met de indeling Zwevend met dock.", page: "", standaard: true },
        { id: "spiekbriefje", group: "balk", glyph: "󰌌", title: "Spiekbriefje bij Super",
          hint: "Super even vasthouden toont de belangrijkste sneltoetsen.", page: "CheatSheetModule.qml", standaard: false },
        { id: "bureaublad", group: "bureaublad", glyph: "󰥔", title: "Klok en muziek",
          hint: "Grote klok en mediakaart op de wallpaper.", page: "DesktopWidgetsModule.qml", standaard: true },
        { id: "speler", group: "bureaublad", glyph: "󰝚", title: "Speler",
          hint: "Draaitafel, cassette of discman, en de screensaver als je niets doet.", page: "PlayerModule.qml", toggle: false, standaard: true },
        { id: "lichtvlek", group: "bureaublad", glyph: "󰃟", title: "Lichtvlek bij schuiven",
          hint: "Zachte gloed op de wallpaper als je over het werkvlak beweegt.", page: "", standaard: true },
        { id: "zoomknop", group: "bureaublad", glyph: "󰍉", title: "Zoomknop",
          hint: "Knop met het zoompercentage en terug naar 100% als je hebt ingezoomd.", page: "", standaard: true },
        { id: "vensterkaders", group: "bureaublad", glyph: "󰹑", title: "Vensterkaders (Neon)",
          hint: "Technische hoeken en labels rond vensters in de Neon-stijl.", page: "", standaard: true },
        { id: "overzicht", group: "schermen", glyph: "󰕰", title: "Overzicht (Super+Tab)",
          hint: "Al je werkruimtes met vensters in één blik.", page: "OverviewModule.qml", standaard: true },
        { id: "sfeer", group: "schermen", glyph: "󰏘", title: "Sfeer (Super+A)",
          hint: "Stijl, wallpaper en wat je gaat doen, in drie rijen.", page: "SfeerModule.qml", toggle: false, standaard: true },
        { id: "wallpaperkiezer", group: "schermen", glyph: "󰸉", title: "Wallpaperkiezer (Super+Ctrl+W)",
          hint: "Weergave, sorteren, video's en bronnen van de grote kiezer.", page: "WallpaperPickerModule.qml", toggle: false, standaard: true },
        { id: "slot", group: "schermen", glyph: "󰌾", title: "Vergrendelscherm",
          hint: "Wat het slot laat zien naast de klok. Uitzetten kan niet: veiligheid.", page: "LockModule.qml", toggle: false, standaard: true }
    ]

    // Panelen die bij een module horen: staat de module uit, dan gaan ze niet open.
    readonly property var panelModules: ({ "launcher": "launcher", "tophover": "controlecentrum" })

    readonly property string stateFile: Quickshell.env("HOME") + "/.local/state/kingstra/modules.json"
    // Spiekbriefje: Hyprland leest dit bestand (lua/super-hold.lua); een getal = aan.
    readonly property string superHoldFile: Quickshell.env("HOME") + "/.config/kingstra/super-hold"

    property var choices: ({})
    property real superHoldSeconds: 0

    function find(id) {
        for (let i = 0; i < list.length; i++)
            if (list[i].id === id) return list[i];
        return null;
    }

    function inGroup(group) {
        return list.filter(m => m.group === group);
    }

    function entry(id) {
        let raw = choices[id];
        if (raw === true || raw === false) return { aan: raw };
        return raw && typeof raw === "object" ? raw : ({});
    }

    function on(id) {
        if (id === "spiekbriefje") return superHoldSeconds > 0;
        let m = find(id);
        if (m && m.toggle === false) return true;
        let e = entry(id);
        if (e.aan !== undefined) return e.aan === true;
        return m ? m.standaard !== false : true;
    }

    function opt(id, key, fallback) {
        let e = entry(id);
        return e[key] !== undefined ? e[key] : fallback;
    }

    function panelAllowed(entryId) {
        let id = panelModules[entryId];
        return id === undefined || on(id);
    }

    function setOpt(id, key, value) {
        let next = Object.assign({}, choices);
        let e = Object.assign({}, entry(id));
        e[key] = value;
        next[id] = e;
        choices = next;
        save();
    }

    function set(id, value) {
        if (id === "spiekbriefje") {
            setSuperHold(value ? 0.8 : 0);
            return;
        }
        setOpt(id, "aan", value === true);
    }

    function setSuperHold(seconds) {
        superHoldSeconds = seconds;
        writeFile(superHoldFile, seconds > 0 ? String(seconds) : "uit");
    }

    function save() {
        writeFile(stateFile, JSON.stringify(choices, null, 2));
    }

    function writeFile(path, content) {
        Quickshell.execDetached(["sh", "-c",
            "mkdir -p \"$(dirname \"$1\")\" && printf '%s\\n' \"$2\" > \"$1.tmp\" && mv -f \"$1.tmp\" \"$1\"",
            "sh", path, content]);
    }

    FileView {
        path: root.stateFile
        preload: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                let data = JSON.parse(text() || "{}");
                root.choices = (data && typeof data === "object" && !Array.isArray(data)) ? data : ({});
            } catch (e) {}
        }
    }

    FileView {
        path: root.superHoldFile
        preload: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            let secs = Number(String(text() || "").trim().replace(",", "."));
            root.superHoldSeconds = isFinite(secs) && secs > 0 ? secs : 0;
        }
        onLoadFailed: root.superHoldSeconds = 0
    }
}
