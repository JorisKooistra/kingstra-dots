import QtQuick
import QtQuick.Layouts
import "../"
import "../../"

// Module Vergrendelscherm: wat het slot naast klok en wachtwoord laat zien
// (Lock.qml, "glance"). Het slot zelf kan niet uit.
Item {
    id: root
    signal pageRequested(string page)
    implicitHeight: body.implicitHeight
    MatugenColors { id: pal }
    readonly property var c: pal

    readonly property var parts: [
        { key: "muziek", title: "Muziek", hint: "Wat er speelt, met knoppen om te pauzeren of door te gaan." },
        { key: "agenda", title: "Volgende afspraak", hint: "De eerstvolgende afspraak van vandaag of morgen." },
        { key: "meldingen", title: "Meldingen", hint: "Hoeveel meldingen per app, zonder de inhoud." }
    ]

    ColumnLayout {
        id: body
        width: parent.width
        spacing: 16
        SimpleCard {
            colors: root.c
            glyph: "󰌾"
            heading: "Op het slot"
            hint: "Geldt de volgende keer dat je vergrendelt."
            Repeater {
                model: root.parts
                delegate: SimpleSwitch {
                    required property var modelData
                    colors: root.c
                    label: modelData.title
                    hint: modelData.hint
                    checked: ShellModules.opt("slot", modelData.key, true) !== false
                    onToggled: (v) => ShellModules.setOpt("slot", modelData.key, v)
                }
            }
            SimpleChip { colors: root.c; glyph: "󰒲"; label: "Wanneer vergrendelen…"; onTriggered: root.pageRequested("sessie") }
        }
    }
}
