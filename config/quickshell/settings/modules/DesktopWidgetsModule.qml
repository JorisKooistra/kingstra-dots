import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../"
import "../../"

// Module Klok en muziek: de klok en mediakaart op de wallpaper. Bewaard in
// ~/.local/state/kingstra/desktop-widgets.json (zelfde bestand als
// `kingstra widgets`); desktop/DesktopWidgets.qml leest het zelf.
Item {
    id: root
    signal pageRequested(string page)
    implicitHeight: body.implicitHeight
    MatugenColors { id: pal }
    readonly property var c: pal

    readonly property string stateFile: Quickshell.env("HOME") + "/.local/state/kingstra/desktop-widgets.json"
    property var cfg: ({})

    function setKey(key, value) {
        let next = Object.assign({}, cfg);
        next[key] = value;
        // Oude schakelaar uit `kingstra widgets uit`: de module is nu de baas.
        next.enabled = true;
        cfg = next;
        ShellModules.writeFile(stateFile, JSON.stringify(next));
    }

    FileView {
        path: root.stateFile
        preload: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                let d = JSON.parse(text() || "{}");
                root.cfg = d && typeof d === "object" ? d : ({});
            } catch (e) {}
        }
    }

    ColumnLayout {
        id: body
        width: parent.width
        spacing: 16
        SimpleCard {
            colors: root.c
            glyph: "󰥔"
            heading: "Klok"
            hint: "Je ziet hem op een lege werkruimte; vensters liggen erboven."
            SimpleChoice {
                colors: root.c
                label: "Plek"
                options: [{id: "top-left", title: "Linksboven"}, {id: "top-right", title: "Rechtsboven"}, {id: "center", title: "Midden"}, {id: "bottom-left", title: "Linksonder"}, {id: "bottom-right", title: "Rechtsonder"}]
                current: String(root.cfg.clock || "top-left")
                onPicked: (value) => root.setKey("clock", value)
            }
        }
        SimpleCard {
            colors: root.c
            glyph: "󰝚"
            heading: "Muziek"
            hint: "Een kaart met wat er speelt, alleen als er iets speelt."
            SimpleSwitch {
                colors: root.c
                label: "Mediakaart"
                checked: root.cfg.media !== false
                onToggled: (on) => root.setKey("media", on)
            }
            SimpleChip { colors: root.c; glyph: "󰝚"; label: "Welke speler en screensaver…"; onTriggered: root.pageRequested("modules/speler") }
        }
    }
}
