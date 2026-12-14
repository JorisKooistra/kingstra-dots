import QtQuick
import QtQuick.Layouts
import "../"
import "../../"

// Module Overzicht (Super+Tab). Keuzes in modules.json › overzicht; het
// overzicht (overview/common/Config.qml) leest ze bij elke keer openen.
// Op een ruimtelijke werkruimte opent Super+Tab de werkvlakkaart; die
// volgt deze keuzes niet.
Item {
    id: root
    signal pageRequested(string page)
    implicitHeight: body.implicitHeight
    MatugenColors { id: pal }
    readonly property var c: pal
    readonly property bool on: ShellModules.on("overzicht")

    ColumnLayout {
        id: body
        width: parent.width
        spacing: 16
        SimpleCard {
            colors: root.c
            glyph: "󰕰"
            heading: "Hoe het eruitziet"
            hint: "Geldt de volgende keer dat je Super+Tab drukt."
            SimpleChoice {
                colors: root.c
                label: "Grootte van de werkruimtes"
                options: [{id: "klein", title: "Klein"}, {id: "normaal", title: "Normaal"}, {id: "groot", title: "Groot"}]
                current: String(ShellModules.opt("overzicht", "grootte", "normaal"))
                allowed: root.on
                onPicked: (value) => ShellModules.setOpt("overzicht", "grootte", value)
            }
            SimpleChoice {
                colors: root.c
                label: "Rijen"
                options: [{id: "1", title: "1"}, {id: "2", title: "2"}, {id: "3", title: "3"}]
                current: String(ShellModules.opt("overzicht", "rijen", "2"))
                allowed: root.on
                onPicked: (value) => ShellModules.setOpt("overzicht", "rijen", value)
            }
            SimpleChoice {
                colors: root.c
                label: "Vensters"
                hint: "Live beweegt mee, Rustig ververst alleen bij een wijziging (zuiniger), Uit toont alleen iconen."
                options: [{id: "live", title: "Live"}, {id: "rustig", title: "Rustig"}, {id: "uit", title: "Uit"}]
                current: String(ShellModules.opt("overzicht", "voorbeelden", "live"))
                allowed: root.on
                onPicked: (value) => ShellModules.setOpt("overzicht", "voorbeelden", value)
            }
            SimpleSwitch {
                colors: root.c
                label: "Achtergrond dimmen"
                checked: ShellModules.opt("overzicht", "dimmen", true) !== false
                allowed: root.on
                onToggled: (v) => ShellModules.setOpt("overzicht", "dimmen", v)
            }
            SimpleSwitch {
                colors: root.c
                label: "Lege rijen tonen"
                checked: ShellModules.opt("overzicht", "legeRijen", true) !== false
                allowed: root.on
                onToggled: (v) => ShellModules.setOpt("overzicht", "legeRijen", v)
            }
            SimpleSwitch {
                colors: root.c
                label: "Speciale werkruimtes"
                hint: "Spotify, Discord en het magische vak als extra rij."
                checked: ShellModules.opt("overzicht", "speciaal", true) !== false
                allowed: root.on
                onToggled: (v) => ShellModules.setOpt("overzicht", "speciaal", v)
            }
        }
    }
}
