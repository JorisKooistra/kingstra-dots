pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// ShellModules: welke onderdelen van de shell aan staan.
//
// Elk onderdeel dat je los kunt aan- en uitzetten staat hieronder in `list`,
// met een vaste id, een naam en een korte uitleg. De shell laadt zo'n
// onderdeel via een LazyLoader met `active: ShellModules.on("<id>")`; staat
// het uit, dan wordt het niet geladen en kost het ook niets.
//
// Keuzes staan buiten de repo in ~/.local/state/kingstra/modules.json:
//   { "bureaublad": true, "lichtvlek": false }
// Wat daar niet in staat volgt `standaard` uit de lijst, dus een nieuw
// onderdeel staat meteen goed. De instellingen-app (Modules) schrijft het
// bestand; de bar ziet de wijziging zelf en laadt of sluit het onderdeel.
//
// Nieuw onderdeel toevoegen: regel in `list` erbij en in TopBar.qml (of
// waar het hoort) de LazyLoader op ShellModules.on("<id>") zetten.
Item {
    id: root

    readonly property var list: [
        { id: "bureaublad", glyph: "󰥔", title: "Klok en muziek op het bureaublad",
          hint: "Grote klok en mediakaart op de wallpaper, met de draaitafel-screensaver.", standaard: true },
        { id: "lichtvlek", glyph: "󰃟", title: "Lichtvlek bij schuiven",
          hint: "Zachte gloed op de wallpaper als je over het werkvlak beweegt.", standaard: true },
        { id: "zoomknop", glyph: "󰍉", title: "Zoomknop",
          hint: "Knop met het zoompercentage en terug naar 100% als je hebt ingezoomd.", standaard: true }
    ]

    readonly property string stateFile: Quickshell.env("HOME") + "/.local/state/kingstra/modules.json"
    property var choices: ({})

    function find(id) {
        for (let i = 0; i < list.length; i++)
            if (list[i].id === id) return list[i];
        return null;
    }

    function on(id) {
        if (choices[id] !== undefined) return choices[id] === true;
        let m = find(id);
        return m ? m.standaard !== false : true;
    }

    function set(id, value) {
        let next = Object.assign({}, choices);
        next[id] = value === true;
        choices = next;
        Quickshell.execDetached(["sh", "-c",
            "mkdir -p \"$(dirname \"$1\")\" && printf '%s\\n' \"$2\" > \"$1.tmp\" && mv -f \"$1.tmp\" \"$1\"",
            "sh", stateFile, JSON.stringify(next, null, 2)]);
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
}
