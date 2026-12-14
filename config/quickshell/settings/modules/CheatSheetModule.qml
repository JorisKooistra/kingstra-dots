import QtQuick
import QtQuick.Layouts
import Quickshell
import "../"
import "../../"

// Module Spiekbriefje: Super vasthouden toont de belangrijkste sneltoetsen.
// Hyprland (lua/super-hold.lua) leest ~/.config/kingstra/super-hold bij het
// laden van de config; een wijziging geldt dus na Hyprland herladen.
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
            glyph: "󰌌"
            heading: "Hoe lang vasthouden"
            hint: "Een Super-sneltoets, klik of muisbeweging breekt het af, dus gewoon Super gebruiken laat niets zien."
            SimpleChoice {
                colors: root.c
                options: [{id: "0.5", title: "Kort"}, {id: "0.8", title: "Normaal"}, {id: "1.5", title: "Lang"}, {id: "2", title: "Heel lang"}]
                current: String(ShellModules.superHoldSeconds)
                allowed: ShellModules.superHoldSeconds > 0
                blockedReason: "Zet de module eerst aan."
                onPicked: (value) => ShellModules.setSuperHold(Number(value))
            }
            Text {
                Layout.fillWidth: true
                text: "Aan, uit of een andere tijd geldt nadat Hyprland opnieuw geladen is (of na opnieuw inloggen)."
                color: root.c.subtext0
                font.family: ThemeConfig.uiFont
                font.pixelSize: 12
                wrapMode: Text.Wrap
            }
            SimpleChip {
                colors: root.c
                glyph: "󰑓"
                label: "Hyprland nu herladen"
                onTriggered: Quickshell.execDetached(["hyprctl", "reload"])
            }
        }
    }
}
