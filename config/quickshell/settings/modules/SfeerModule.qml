import QtQuick
import QtQuick.Layouts
import "../"
import "../../"

// Module Sfeer (Super+A): welke rijen hij toont. Pijltjes en 1–3 lopen
// alleen langs de zichtbare rijen (control/ControlOverlay.qml).
Item {
    id: root
    signal pageRequested(string page)
    implicitHeight: body.implicitHeight
    MatugenColors { id: pal }
    readonly property var c: pal

    readonly property var rows: [
        { key: "stijl", title: "Stijl", hint: "Je bewaarde stijlen, Willekeurig en Aanpassen." },
        { key: "wallpaper", title: "Wallpaper", hint: "Je nieuwste wallpapers en de grote kiezer." },
        { key: "stand", title: "Wat ga je doen", hint: "Werken, kijken en luisteren, spelen en zen." }
    ]
    readonly property int shownCount: rows.filter(r => ShellModules.opt("sfeer", r.key, true) !== false).length

    ColumnLayout {
        id: body
        width: parent.width
        spacing: 16
        SimpleCard {
            colors: root.c
            glyph: "󰏘"
            heading: "Rijen"
            hint: "Minstens één rij blijft staan."
            Repeater {
                model: root.rows
                delegate: SimpleSwitch {
                    required property var modelData
                    readonly property bool isOn: ShellModules.opt("sfeer", modelData.key, true) !== false
                    colors: root.c
                    label: modelData.title
                    hint: modelData.hint
                    checked: isOn
                    allowed: !isOn || root.shownCount > 1
                    blockedReason: "Dit is de laatste rij die nog aan staat."
                    onToggled: (v) => ShellModules.setOpt("sfeer", modelData.key, v)
                }
            }
        }
    }
}
