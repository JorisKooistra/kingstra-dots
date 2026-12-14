import QtQuick
import QtQuick.Layouts
import Quickshell
import "../"

// Modules: onderdelen van de shell los aan- en uitzetten. De lijst zelf
// staat in ShellModules.qml; deze pagina toont alleen schakelaars. Een
// onderdeel dat uit staat wordt door de bar niet geladen.
Item {
    id: root
    signal pageRequested(string page)
    property real unit: 1.0

    MatugenColors { id: pageColors }
    readonly property var c: pageColors

    Flickable {
        anchors.fill: parent
        anchors.margins: 22
        contentHeight: body.implicitHeight + 24
        contentWidth: width
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: body
            width: parent.width
            spacing: 16

            Text { text: "Modules"; color: root.c.text; font.family: ThemeConfig.uiFont; font.pixelSize: 24; font.bold: true }
            Text {
                Layout.fillWidth: true
                text: "Zet onderdelen van de shell aan of uit. Wat uit staat, wordt niet geladen."
                color: root.c.subtext0
                font.family: ThemeConfig.uiFont
                font.pixelSize: 12
                wrapMode: Text.Wrap
            }

            SimpleCard {
                colors: root.c
                glyph: "󰐱"
                heading: "Bureaublad"
                hint: "Wat er op de wallpaper en het werkvlak verschijnt."
                Repeater {
                    model: ShellModules.list
                    delegate: SimpleSwitch {
                        required property var modelData
                        colors: root.c
                        label: modelData.title
                        hint: modelData.hint
                        checked: ShellModules.on(modelData.id)
                        onToggled: (on) => ShellModules.set(modelData.id, on)
                    }
                }
            }
        }
    }
}
