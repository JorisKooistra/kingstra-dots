import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../"
import "../../"

// Module Eiland: welke soorten dingen het eiland toont. Bewaard in
// ~/.local/state/kingstra/island.json, hetzelfde bestand als
// `kingstra eiland`; het eiland leest het zelf.
Item {
    id: root
    signal pageRequested(string page)
    implicitHeight: body.implicitHeight
    MatugenColors { id: pal }
    readonly property var c: pal

    readonly property string stateFile: Quickshell.env("HOME") + "/.local/state/kingstra/island.json"
    property var cfg: ({})
    readonly property var parts: [
        { key: "osd", title: "Volume en helderheid", hint: "Kort balkje als je een toets voor volume of helderheid gebruikt." },
        { key: "notifications", title: "Meldingen", hint: "Nieuwe meldingen in het eiland. Uit: als losse kaartjes (module Meldingen-popups)." },
        { key: "live", title: "Muziek en privacy", hint: "Wat er speelt, en of je microfoon, camera of scherm gebruikt wordt." },
        { key: "feedback", title: "Bevestigingen", hint: "Schermafbeelding, indeling of modus gewisseld, met Ongedaan maken." }
    ]

    function setPart(key, on) {
        let next = Object.assign({}, cfg);
        next[key] = on;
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
            glyph: "󰍡"
            heading: "Wat het toont"
            hint: "Het eiland groeit onder het midden van de balk en krimpt weer als het klaar is."
            Repeater {
                model: root.parts
                delegate: SimpleSwitch {
                    required property var modelData
                    colors: root.c
                    label: modelData.title
                    hint: modelData.hint
                    checked: root.cfg[modelData.key] !== false
                    allowed: ShellModules.on("eiland")
                    blockedReason: "Zet de module eerst aan."
                    onToggled: (on) => root.setPart(modelData.key, on)
                }
            }
        }
    }
}
