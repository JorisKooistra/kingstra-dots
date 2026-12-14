import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import "../"
import "../../"

// Module Zijbalk: verbergen en wat erin staat, voor het scherm waar je nu
// bent en de stand waarin je zit (ScreenProfiles). Volgorde, tweede zijbalk
// en eigen apps staan op de pagina Zijbalk-indeling.
Item {
    id: root
    signal pageRequested(string page)
    implicitHeight: body.implicitHeight
    MatugenColors { id: pal }
    readonly property var c: pal

    readonly property string screenName: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    readonly property var profile: ScreenProfiles.profile(screenName)
    readonly property var modeData: ScreenProfiles.state.presets[profile.mode] || ({})
    readonly property var railItems: profile.rail.modules !== undefined ? profile.rail.modules : (modeData.modules || [])
    readonly property bool autohide: profile.rail.autohide !== undefined ? profile.rail.autohide : modeData.bar_autohide === true
    readonly property var standNames: ({office: "Werken", media: "Kijken en luisteren", gaming: "Spelen"})
    readonly property string standName: standNames[profile.mode] || profile.mode

    function setScreen(field, value) {
        if (!screenName) return;
        ScreenProfiles.action(["set", screenName, field, JSON.stringify(value)]);
    }
    function toggleItem(id) {
        let next = railItems.slice(), index = next.indexOf(id);
        if (index >= 0) next.splice(index, 1); else next.push(id);
        setScreen("rail.modules", next);
    }

    ColumnLayout {
        id: body
        width: parent.width
        spacing: 16
        SimpleCard {
            colors: root.c
            glyph: "󰕮"
            heading: "Zijbalk op " + (root.screenName || "dit scherm")
            hint: root.screenName ? "Geldt voor " + root.screenName + " in de stand " + root.standName + "." : "Geen scherm gevonden."
            SimpleSwitch {
                colors: root.c
                label: "Verbergen als je hem niet gebruikt"
                hint: "Raak de rand van het scherm aan om hem terug te halen."
                checked: root.autohide
                allowed: !!root.screenName && !ScreenProfiles.busy
                blockedReason: "Even geduld, de vorige wijziging wordt nog bewaard."
                onToggled: (on) => root.setScreen("rail.autohide", on)
            }
            Text { text: "Wat staat erin"; color: root.c.text; font.family: ThemeConfig.uiFont; font.pixelSize: 13; font.weight: Font.DemiBold }
            Flow {
                Layout.fillWidth: true
                spacing: 7
                Repeater {
                    model: [{id: "workspaces", title: "Werkruimtes"}, {id: "clock", title: "Klok"}, {id: "volume", title: "Geluid"}, {id: "network", title: "Netwerk"}, {id: "bluetooth", title: "Bluetooth"}, {id: "battery", title: "Batterij"}, {id: "notifications", title: "Meldingen"}, {id: "media_controls", title: "Media"}, {id: "updates", title: "Updates"}, {id: "cpu_temp", title: "Systeem"}]
                    delegate: SimpleChip {
                        required property var modelData
                        colors: root.c
                        label: modelData.title
                        glyph: chosen ? "󰄬" : ""
                        chosen: root.railItems.indexOf(modelData.id) >= 0
                        allowed: !!root.screenName && !ScreenProfiles.busy
                        onTriggered: root.toggleItem(modelData.id)
                    }
                }
            }
            Flow {
                Layout.fillWidth: true
                spacing: 7
                SimpleChip { colors: root.c; glyph: "󰕮"; label: "Volgorde, tweede zijbalk en eigen apps…"; onTriggered: root.pageRequested("rail") }
                SimpleChip { colors: root.c; glyph: "󰍹"; label: "Per scherm anders…"; onTriggered: root.pageRequested("perscherm") }
                SimpleChip { colors: root.c; glyph: "󰑓"; label: "Standaard herstellen"; allowed: !!root.screenName && !ScreenProfiles.busy; onTriggered: ScreenProfiles.action(["reset", root.screenName]) }
            }
        }
    }
}
