import QtQuick
import QtQuick.Layouts
import Quickshell
import "../"
import "modules"

// Modules: elk onderdeel van de shell met een eigen pagina, zoals in
// Cykler. Eerst de lijst (per groep een rij per module, met of hij aan
// staat); een rij opent de pagina van die module met bovenaan Aan en
// daaronder zijn eigen instellingen (settings/modules/<Naam>.qml).
// De lijst zelf staat in ShellModules.qml.
Item {
    id: root
    signal pageRequested(string page)
    property real unit: 1.0

    // Open module; "" = de lijst.
    property string openId: ""
    readonly property var openModule: openId !== "" ? ShellModules.find(openId) : null

    function openModuleNamed(id) {
        openId = ShellModules.find(String(id || "")) ? String(id) : "";
    }

    MatugenColors { id: pageColors }
    readonly property var c: pageColors

    component Note: Text {
        Layout.fillWidth: true
        color: root.c.subtext0
        font.family: ThemeConfig.uiFont
        font.pixelSize: 12
        wrapMode: Text.Wrap
    }

    // Eén rij in de lijst: icoon, naam, uitleg, stand en pijltje.
    component ModuleRow: Rectangle {
        id: row
        required property var module
        readonly property bool isOn: ShellModules.on(module.id)
        Layout.fillWidth: true
        implicitHeight: rowLine.implicitHeight + 20
        radius: Math.max(10, ThemeConfig.styleWidgetRadius - 4)
        color: rowMa.containsMouse ? Qt.alpha(root.c.primary, 0.10) : "transparent"
        Behavior on color { ColorAnimation { duration: ThemeConfig.duration(160) } }

        RowLayout {
            id: rowLine
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 12
            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                radius: 16
                color: Qt.alpha(row.isOn ? root.c.primary : root.c.subtext0, 0.16)
                Behavior on color { ColorAnimation { duration: ThemeConfig.duration(200) } }
                Text {
                    anchors.centerIn: parent
                    text: row.module.glyph
                    color: row.isOn ? root.c.primary : root.c.subtext0
                    font.family: ThemeConfig.iconFont
                    font.pixelSize: 15
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: row.module.title
                    color: root.c.text
                    font.family: ThemeConfig.uiFont
                    font.pixelSize: 13
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    text: row.module.hint
                    color: root.c.subtext0
                    font.family: ThemeConfig.uiFont
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }
            Text {
                text: row.module.toggle === false ? "Altijd aan" : row.isOn ? "Aan" : "Uit"
                color: row.isOn ? root.c.primary : root.c.subtext0
                font.family: ThemeConfig.uiFont
                font.pixelSize: 12
            }
            Text {
                text: "󰅂"
                color: root.c.subtext0
                font.family: ThemeConfig.iconFont
                font.pixelSize: 14
            }
        }
        MouseArea {
            id: rowMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.openId = row.module.id
        }
    }

    // ── Lijst ─────────────────────────────────────────────────────────────
    Flickable {
        id: listView
        anchors.fill: parent
        anchors.margins: 22
        contentHeight: listBody.implicitHeight + 24
        contentWidth: width
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        opacity: root.openId === "" ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: ThemeConfig.duration(200); easing.type: Easing.OutCubic } }

        ColumnLayout {
            id: listBody
            width: parent.width
            spacing: 16

            Text { text: "Modules"; color: root.c.text; font.family: ThemeConfig.uiFont; font.pixelSize: 24; font.bold: true }
            Note { text: "Elk onderdeel van de shell met zijn eigen instellingen. Wat uit staat, wordt niet geladen." }

            Repeater {
                model: ShellModules.groups
                delegate: SimpleCard {
                    id: groupCard
                    required property var modelData
                    colors: root.c
                    heading: modelData.title
                    hint: modelData.hint
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Repeater {
                            model: ShellModules.inGroup(groupCard.modelData.id)
                            delegate: ModuleRow {
                                required property var modelData
                                module: modelData
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Pagina van één module ─────────────────────────────────────────────
    Flickable {
        id: detailView
        anchors.fill: parent
        anchors.margins: 22
        contentHeight: detailBody.implicitHeight + 24
        contentWidth: width
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        opacity: root.openId !== "" ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: ThemeConfig.duration(200); easing.type: Easing.OutCubic } }
        onVisibleChanged: if (visible) contentY = 0

        ColumnLayout {
            id: detailBody
            width: parent.width
            spacing: 16

            SimpleChip {
                colors: root.c
                glyph: "󰅁"
                label: "Modules"
                onTriggered: root.openId = ""
            }

            Text {
                text: root.openModule ? root.openModule.title : ""
                color: root.c.text
                font.family: ThemeConfig.uiFont
                font.pixelSize: 24
                font.bold: true
            }
            Note { text: root.openModule ? root.openModule.hint : "" }

            SimpleCard {
                visible: !!root.openModule && root.openModule.toggle !== false
                colors: root.c
                glyph: root.openModule ? root.openModule.glyph : ""
                heading: "Module"
                hint: "Uit = niet geladen en niet zichtbaar. Je instellingen blijven bewaard."
                SimpleSwitch {
                    colors: root.c
                    label: "Aan"
                    checked: root.openModule ? ShellModules.on(root.openModule.id) : false
                    onToggled: (on) => ShellModules.set(root.openModule.id, on)
                }
            }

            Loader {
                id: modulePage
                Layout.fillWidth: true
                active: !!root.openModule && root.openModule.page !== ""
                source: active ? "modules/" + root.openModule.page : ""
                onLoaded: item.pageRequested.connect(root.pageRequested)
            }
        }
    }
}
