import QtQuick
import QtQuick.Layouts
import "../"
import "../../"

// Module Launcher: wat er naast apps verschijnt als je gewoon typt.
// Voorvoegsels (F1) werken altijd, ook als een groep hier uit staat.
Item {
    id: root
    signal pageRequested(string page)
    implicitHeight: body.implicitHeight
    MatugenColors { id: pal }
    readonly property var c: pal

    readonly property var parts: [
        { key: "recent", title: "Recent", hint: "Wat je laatst opende, bij een leeg zoekveld." },
        { key: "rekenen", title: "Rekenen", hint: "Een som typen geeft meteen de uitkomst." },
        { key: "acties", title: "Acties", hint: "Vergrendelen, schermafbeelding, thema en meer." },
        { key: "vensters", title: "Open vensters", hint: "Springen naar een venster dat al open staat." },
        { key: "instellingen", title: "Instellingen", hint: "Een instelling zoeken en er meteen heen gaan." }
    ]

    ColumnLayout {
        id: body
        width: parent.width
        spacing: 16
        SimpleCard {
            colors: root.c
            glyph: "󰍉"
            heading: "Wat hij laat zien"
            hint: "Apps staan er altijd in. Met F1 zie je de voorvoegsels; die werken altijd."
            Repeater {
                model: root.parts
                delegate: SimpleSwitch {
                    required property var modelData
                    colors: root.c
                    label: modelData.title
                    hint: modelData.hint
                    checked: ShellModules.opt("launcher", modelData.key, true) === true
                    onToggled: (on) => ShellModules.setOpt("launcher", modelData.key, on)
                }
            }
        }
    }
}
