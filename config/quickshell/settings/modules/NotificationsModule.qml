import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../"
import "../../"

// Module Meldingen-popups: de kaartjes voor nieuwe meldingen. Toont het
// eiland meldingen, dan zie je deze kaartjes niet.
Item {
    id: root
    signal pageRequested(string page)
    implicitHeight: body.implicitHeight
    MatugenColors { id: pal }
    readonly property var c: pal

    readonly property string home: Quickshell.env("HOME")
    readonly property string control: home + "/.config/quickshell/notifications/notification_control.sh"
    readonly property string dndFile: home + "/.local/state/kingstra/notification-dnd"
    property bool dnd: false
    property var island: ({})
    readonly property bool islandTakes: ShellModules.on("eiland") && island.notifications !== false

    FileView {
        path: root.dndFile
        preload: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.dnd = text().trim() === "1"
    }
    FileView {
        path: root.home + "/.local/state/kingstra/island.json"
        preload: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.island = JSON.parse(text() || "{}") || ({}); } catch (e) {} }
    }

    ColumnLayout {
        id: body
        width: parent.width
        spacing: 16
        SimpleCard {
            colors: root.c
            glyph: "󰂚"
            heading: "Kaartjes"
            hint: root.islandTakes ? "Nu toont het eiland je meldingen, dus deze kaartjes zie je niet. Zet in Eiland › Meldingen uit om ze terug te krijgen."
                : "Nieuwe meldingen verschijnen als kaartje naast de zijbalk."
            SimpleSwitch {
                colors: root.c
                label: "Niet storen"
                hint: "Meldingen komen stil binnen; je vindt ze in het meldingencentrum (Super+N)."
                checked: root.dnd
                onToggled: (on) => { root.dnd = on; Quickshell.execDetached(["bash", root.control, on ? "dnd-on" : "dnd-off"]); }
            }
            Flow {
                Layout.fillWidth: true
                spacing: 7
                SimpleChip { colors: root.c; glyph: "󰍡"; label: "Eiland…"; onTriggered: root.pageRequested("modules/eiland") }
                SimpleChip { colors: root.c; glyph: "󰂛"; label: "Per app en nachtlicht…"; onTriggered: root.pageRequested("rust") }
            }
        }
    }
}
