import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../"
import "../../"

// Module Speler: welke speler op het bureaublad staat en wanneer hij
// schermvullend opent als screensaver (desktop-widgets.json › vinylSaver).
Item {
    id: root
    signal pageRequested(string page)
    implicitHeight: body.implicitHeight
    MatugenColors { id: pal }
    readonly property var c: pal

    readonly property string stateFile: Quickshell.env("HOME") + "/.local/state/kingstra/desktop-widgets.json"
    property var cfg: ({})
    readonly property string saver: cfg.vinylSaver !== undefined ? String(Math.max(0, Number(cfg.vinylSaver) || 0)) : "120"

    function setSaver(value) {
        let next = Object.assign({}, cfg);
        next.vinylSaver = Number(value);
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
            glyph: "󰝚"
            heading: "Speler op het bureaublad"
            hint: "Klik op de speler voor de grote weergave. Geldt voor de huidige stijl."
            SimpleChoice {
                colors: root.c
                options: [{id: "theme", title: "Bij stijl"}, {id: "vinyl", title: "Plaat"}, {id: "cassette", title: "Cassette"}, {id: "discman", title: "Discman"}, {id: "cover", title: "Hoes"}]
                current: PlayerChoice.current !== "" ? PlayerChoice.current : "theme"
                onPicked: (value) => PlayerChoice.set(value)
            }
        }
        SimpleCard {
            colors: root.c
            glyph: "󰒲"
            heading: "Screensaver"
            hint: "Speelt er muziek en doe je een tijdje niets, dan opent de speler schermvullend."
            SimpleChoice {
                colors: root.c
                options: [{id: "0", title: "Nooit"}, {id: "60", title: "1 min"}, {id: "120", title: "2 min"}, {id: "300", title: "5 min"}, {id: "600", title: "10 min"}]
                current: root.saver
                onPicked: (value) => root.setSaver(value)
            }
        }
    }
}
