import QtQuick
import QtQuick.Layouts
import "../"
import "../../"

// Module Statusstrook: rand en hoogte. "Bij stijl" volgt de gekozen stijl;
// een andere keuze gaat erover heen (ThemeConfig leest ShellModules).
Item {
    id: root
    signal pageRequested(string page)
    implicitHeight: body.implicitHeight
    MatugenColors { id: pal }
    readonly property var c: pal

    ColumnLayout {
        id: body
        width: parent.width
        spacing: 16
        SimpleCard {
            colors: root.c
            glyph: "󰍜"
            heading: "Plek en maat"
            hint: ThemeConfig.themeStripEnabled ? "Bij stijl = zoals je stijl hem neerzet." : "Je huidige stijl heeft geen statusstrook; deze keuzes gelden zodra een stijl er wel een heeft."
            SimpleChoice {
                colors: root.c
                label: "Rand"
                options: [{id: "stijl", title: "Bij stijl"}, {id: "boven", title: "Boven"}, {id: "onder", title: "Onder"}]
                current: String(ShellModules.opt("statusstrook", "rand", "stijl"))
                allowed: ShellModules.on("statusstrook")
                blockedReason: "Zet de module eerst aan."
                onPicked: (value) => ShellModules.setOpt("statusstrook", "rand", value)
            }
            SimpleChoice {
                colors: root.c
                label: "Hoogte"
                options: [{id: "stijl", title: "Bij stijl"}, {id: "laag", title: "Laag"}, {id: "normaal", title: "Normaal"}, {id: "hoog", title: "Hoog"}]
                current: String(ShellModules.opt("statusstrook", "hoogte", "stijl"))
                allowed: ShellModules.on("statusstrook")
                blockedReason: "Zet de module eerst aan."
                onPicked: (value) => ShellModules.setOpt("statusstrook", "hoogte", value)
            }
            Text {
                Layout.fillWidth: true
                text: "Uit = geen strook; zonder zijbalk zie je dan geen werkruimtes meer. Het eiland blijft werken."
                color: root.c.subtext0
                font.family: ThemeConfig.uiFont
                font.pixelSize: 12
                wrapMode: Text.Wrap
            }
        }
    }
}
