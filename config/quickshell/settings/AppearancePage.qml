import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../"

// Uiterlijk: maak het actieve thema van jou met zes knoppen, Willekeurig en
// Bewaar als stijl (kingstra-stijl, zie config/shared/scripts). Aanpassingen
// komen niet in het thema zelf maar in een eigen bestand per thema
// (~/.local/state/kingstra/theme-overrides), zodat een update ze niet wist
// en "Origineel terug" altijd werkt. Alle losse variabelen blijven onder
// Geavanceerd.
Item {
    id: root
    signal pageRequested(string page)
    property real unit: 1.0

    readonly property string home: Quickshell.env("HOME")
    readonly property string scripts: home + "/.config/hypr/scripts"
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (home + "/.config")
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (home + "/.local/state")
    readonly property var themeTitles: ({matte: "Matte", mono: "Mono", "mono-accent": "Mono accent", neon: "Neon", organic: "Organic", paper: "Paper"})

    property string themeId: ""
    property var themeData: ({})
    property bool customized: false
    property bool busy: false
    property string errorText: ""

    // Wat de knoppen nu tonen: tijdens toepassen al de nieuwe keuze. De
    // vertaling woord -> themawaarden staat alleen in kingstra-stijl.py.
    property var pending: ({})
    property var stand: ({})
    property string saveName: ""

    MatugenColors { id: pageColors }
    readonly property var c: pageColors

    readonly property var fontChoices: {
        let out = (stand.letters || []).slice(0, 4).map(f => ({id: f, title: f}));
        let current = String(stand.letter || "");
        if (current !== "" && !out.some(o => o.id === current)) out.unshift({id: current, title: current});
        return out;
    }
    function nowFor(knob) {
        if (pending[knob] !== undefined) return pending[knob];
        return String(stand[knob] !== undefined ? stand[knob] : "");
    }
    readonly property string roundNow: nowFor("hoeken")
    readonly property string spaceNow: nowFor("ruimte")
    readonly property string fontNow: nowFor("letter")
    // Alleen voor het voorbeeld rechts; de echte waarden zet kingstra-stijl.
    readonly property var roundValues: ({hoekig: [2, 4], zacht: [8, 10], gemiddeld: [14, 16], rond: [22, 24]})
    readonly property var spaceValues: ({krap: [2, 6], normaal: [5, 12], ruim: [8, 20]})

    function quote(text) { return "'" + String(text).replace(/'/g, "'\\''") + "'"; }
    function stijl(args, title, undo) {
        if (busy) return;
        busy = true;
        errorText = "";
        applyProc.feedbackTitle = title;
        applyProc.undo = undo || "";
        applyProc.detail = "";
        applyProc.command = ["bash", root.scripts + "/stijl.sh"].concat(args);
        applyProc.running = true;
    }
    function pick(knob, choice, label) {
        if (busy || themeId === "" || nowFor(knob) === choice) return;
        let before = nowFor(knob);
        let next = Object.assign({}, pending);
        next[knob] = choice;
        pending = next;
        stijl(["zet", knob, choice], label,
              before !== "" ? "bash " + quote(scripts + "/stijl.sh") + " zet " + quote(knob) + " " + quote(before) : "");
    }
    function randomStyle() {
        stijl(["willekeurig"], "Willekeurige stijl", "bash " + quote(scripts + "/stijl.sh") + " terug");
        applyProc.detail = "Andere hoeken, ruimte, effecten, kleur en letter";
    }
    function saveStyle() {
        let name = saveName.trim();
        saveName = "";
        stijl(name !== "" ? ["bewaar", name] : ["bewaar"], "Stijl bewaard", "");
    }
    function resetTheme() {
        if (busy || themeId === "") return;
        busy = true;
        errorText = "";
        pending = ({});
        applyProc.feedbackTitle = "Origineel terug";
        applyProc.undo = "";
        applyProc.command = ["bash", "-lc",
            "PATH=\"$HOME/.local/bin:$PATH\"; \"$1\" --reset \"$2\" && kingstra theme \"$2\" >/dev/null",
            "_", scripts + "/theme-update-safe.sh", themeId];
        applyProc.running = true;
    }
    function reload() {
        if (themeId === "") return;
        readProc.command = [scripts + "/theme-read-safe.sh", "--json", configHome + "/kingstra/themes/" + themeId + ".toml"];
        readProc.running = true;
        if (!standProc.running) standProc.running = true;
        customProc.running = true;
    }

    Process {
        id: standProc
        command: ["bash", root.scripts + "/stijl.sh", "stand"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.stand = JSON.parse(this.text); } catch (e) {}
                if (!applyProc.running) root.pending = ({});
            }
        }
    }

    FileView {
        path: root.configHome + "/kingstra/state/theme.json"
        watchChanges: true
        preload: true
        onFileChanged: reload()
        onLoaded: {
            try { root.themeId = String(JSON.parse(text()).name || ""); } catch (e) {}
            root.reload();
        }
    }
    Process {
        id: readProc
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.themeData = JSON.parse(this.text); } catch (e) {}
            }
        }
    }
    Process {
        id: customProc
        command: ["test", "-s", root.stateHome + "/kingstra/theme-overrides/" + root.themeId + ".json"]
        onExited: (code) => root.customized = code === 0
    }
    Process {
        id: applyProc
        property string feedbackTitle: ""
        property string undo: ""
        property string detail: ""
        stderr: StdioCollector { onStreamFinished: if (this.text.trim()) root.errorText = this.text.trim().split("\n").pop() }
        onExited: (code) => {
            root.busy = false;
            root.reload();
            if (code === 0 && feedbackTitle !== "") {
                let args = ["bash", root.scripts + "/feedback.sh"];
                if (undo !== "") args = args.concat(["--undo", undo]);
                Quickshell.execDetached(args.concat(["󰏘", feedbackTitle, detail !== "" ? detail : "Toegepast op " + (root.themeTitles[root.themeId] || root.themeId)]));
            }
        }
    }

    component Note: Text {
        Layout.fillWidth: true
        color: root.c.subtext0
        font.family: ThemeConfig.uiFont
        font.pixelSize: 12
        wrapMode: Text.Wrap
    }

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

            Text { text: "Uiterlijk"; color: root.c.text; font.family: ThemeConfig.uiFont; font.pixelSize: 24; font.bold: true }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Note {
                    text: root.themeId !== "" ? "Je past " + (root.themeTitles[root.themeId] || root.themeId) + " aan. Ander thema of wallpaper kies je met Super+A."
                        : "Thema wordt geladen…"
                }
                SimpleChip {
                    colors: root.c
                    glyph: "󰏘"
                    label: "Sfeer openen"
                    onTriggered: Quickshell.execDetached(["bash", root.scripts + "/qs_manager.sh", "toggle", "bediening"])
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 16

                SimpleCard {
                    colors: root.c
                    Layout.alignment: Qt.AlignTop
                    glyph: "󰏘"
                    heading: "Maak het van jou"
                    hint: root.busy ? "Wordt toegepast…" : "Elke keuze werkt meteen. Het thema zelf blijft heel."
                    SimpleChoice {
                        colors: root.c
                        label: "Hoeken"
                        hint: "Vensters, panelen en knoppen."
                        options: [{id: "hoekig", title: "Hoekig"}, {id: "zacht", title: "Zacht"}, {id: "gemiddeld", title: "Gemiddeld"}, {id: "rond", title: "Rond"}]
                        current: root.roundNow
                        allowed: !root.busy
                        onPicked: (v) => root.pick("hoeken", v, "Hoeken: " + v)
                    }
                    SimpleChoice {
                        colors: root.c
                        label: "Ruimte"
                        hint: "Tussen vensters en binnen panelen."
                        options: [{id: "krap", title: "Krap"}, {id: "normaal", title: "Normaal"}, {id: "ruim", title: "Ruim"}]
                        current: root.spaceNow
                        allowed: !root.busy
                        onPicked: (v) => root.pick("ruimte", v, "Ruimte: " + v)
                    }
                    SimpleChoice {
                        colors: root.c
                        label: "Effecten"
                        hint: "Blur, schaduw, glas en gloed samen. Normaal is wat het thema zelf heeft."
                        options: [{id: "uit", title: "Uit"}, {id: "rustig", title: "Rustig"}, {id: "normaal", title: "Normaal"}, {id: "uitbundig", title: "Uitbundig"}]
                        current: root.nowFor("effecten")
                        allowed: !root.busy
                        onPicked: (v) => root.pick("effecten", v, "Effecten: " + v)
                    }
                    SimpleChoice {
                        colors: root.c
                        label: "Kleur uit je wallpaper"
                        options: [{id: "0", title: "Kleur 1"}, {id: "1", title: "Kleur 2"}, {id: "2", title: "Kleur 3"}, {id: "3", title: "Kleur 4"}]
                        current: root.nowFor("accent")
                        allowed: !root.busy
                        onPicked: (v) => root.pick("accent", v, "Kleur " + (Number(v) + 1))
                    }
                    SimpleChoice {
                        colors: root.c
                        label: "Licht of donker"
                        options: [{id: "donker", title: "Donker", glyph: "󰖔"}, {id: "licht", title: "Licht", glyph: "󰖙"}]
                        current: root.nowFor("modus")
                        allowed: !root.busy
                        onPicked: (v) => root.pick("modus", v, v === "licht" ? "Licht" : "Donker")
                    }
                    SimpleChoice {
                        visible: root.fontChoices.length > 1
                        colors: root.c
                        label: "Lettertype"
                        options: root.fontChoices
                        current: root.fontNow
                        allowed: !root.busy
                        onPicked: (v) => root.pick("letter", v, "Lettertype " + v)
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        SimpleChip {
                            colors: root.c
                            glyph: "󰒝"
                            label: "Willekeurig"
                            allowed: !root.busy
                            onTriggered: root.randomStyle()
                        }
                        SimpleChip {
                            colors: root.c
                            glyph: "󰑓"
                            label: root.customized ? "Origineel terug" : "Dit is het origineel"
                            allowed: root.customized && !root.busy
                            onTriggered: root.resetTheme()
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 34
                            radius: 17
                            color: Qt.alpha(root.c.surface1, 0.35)
                            border.width: 1
                            border.color: nameInput.activeFocus ? root.c.primary : Qt.alpha(root.c.surface2, 0.6)
                            TextInput {
                                id: nameInput
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                verticalAlignment: TextInput.AlignVCenter
                                clip: true
                                text: root.saveName
                                onTextEdited: root.saveName = text
                                onAccepted: root.saveStyle()
                                color: root.c.text
                                selectionColor: Qt.alpha(root.c.primary, 0.4)
                                font.family: ThemeConfig.uiFont
                                font.pixelSize: 12
                            }
                            Text {
                                anchors.fill: nameInput
                                verticalAlignment: Text.AlignVCenter
                                visible: nameInput.text === "" && !nameInput.activeFocus
                                text: "Naam voor deze stijl (mag leeg)"
                                color: root.c.subtext0
                                font.family: ThemeConfig.uiFont
                                font.pixelSize: 12
                            }
                        }
                        SimpleChip {
                            colors: root.c
                            glyph: "󰆓"
                            label: "Bewaar als stijl"
                            allowed: !root.busy
                            onTriggered: root.saveStyle()
                        }
                    }
                    Note { text: "Bewaarde stijlen kies en gooi je weg in Sfeer (Super+A)." }
                    Note { text: root.errorText; visible: text !== ""; color: root.c.red }
                }

                // Voorbeeld: een klein venster en een paneel met de gekozen
                // rondheid, ruimte en letter. Geeft vooraf een idee; het echte
                // resultaat zie je meteen na de klik.
                Rectangle {
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: 280
                    Layout.preferredHeight: 300
                    visible: body.width > 760
                    readonly property var r: root.roundValues[root.roundNow] || [12, 16]
                    readonly property var g: root.spaceValues[root.spaceNow] || [5, 12]
                    radius: 18
                    color: root.c.crust
                    border.width: 1
                    border.color: root.c.shellOutline
                    clip: true
                    Text {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.margins: 12
                        text: "Voorbeeld"
                        color: root.c.subtext0
                        font.family: ThemeConfig.uiFont
                        font.pixelSize: 11
                    }
                    Row {
                        id: previewWindows
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.topMargin: 36 + parent.g[1] / 2
                        anchors.leftMargin: 12 + parent.g[1] / 2
                        anchors.rightMargin: 12 + parent.g[1] / 2
                        height: 150
                        spacing: parent.g[0] * 2
                        Repeater {
                            model: 2
                            Rectangle {
                                required property int index
                                width: (previewWindows.width - previewWindows.spacing) / 2
                                height: previewWindows.height
                                radius: previewWindows.parent.r[0]
                                color: root.c.base
                                border.width: 1
                                border.color: index === 0 ? root.c.primary : root.c.surface1
                                Behavior on radius { NumberAnimation { duration: ThemeConfig.duration(260); easing.type: Easing.OutCubic } }
                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 6
                                    Text { text: index === 0 ? "Notities" : "Muziek"; color: root.c.text; font.family: root.fontNow || ThemeConfig.uiFont; font.pixelSize: 12; font.bold: true }
                                    Repeater {
                                        model: 3
                                        Rectangle { required property int index; width: parent.width * (0.9 - index * 0.2); height: 6; radius: 3; color: root.c.surface1 }
                                    }
                                }
                            }
                        }
                    }
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 12 + parent.g[1] / 2
                        height: 64
                        radius: parent.r[1]
                        color: Qt.alpha(root.c.surface0, 0.9)
                        border.width: 1
                        border.color: root.c.shellOutline
                        Behavior on radius { NumberAnimation { duration: ThemeConfig.duration(260); easing.type: Easing.OutCubic } }
                        Row {
                            anchors.centerIn: parent
                            spacing: 8
                            Repeater {
                                model: ["Wi-Fi", "Geluid", "Licht"]
                                Rectangle {
                                    required property string modelData
                                    required property int index
                                    width: 64
                                    height: 32
                                    radius: Math.min(16, previewWindows.parent.r[1])
                                    color: index === 0 ? Qt.alpha(root.c.primary, 0.85) : root.c.shellRaisedFill
                                    Text { anchors.centerIn: parent; text: parent.modelData; color: index === 0 ? root.c.base : root.c.text; font.family: root.fontNow || ThemeConfig.uiFont; font.pixelSize: 11 }
                                }
                            }
                        }
                    }
                }
            }

            AdvancedSection {
                title: "Geavanceerd"
                icon: "󰒓"
                hint: "Kleurstijl en contrast, lettergroottes, vensters, strook en effecten"
                unit: root.unit
                Note { text: "Hier staat elke themavariabele los. Ook deze wijzigingen gaan in je eigen aanpassingen, dus Origineel terug haalt ze weer weg." }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    SimpleChip { colors: root.c; glyph: "󰏘"; label: "Kleurstijl en contrast…"; onTriggered: root.pageRequested("thema") }
                    SimpleChip { colors: root.c; glyph: "󰒓"; label: "Alle onderdelen…"; onTriggered: root.pageRequested("aanpassen") }
                }
            }
        }
    }
}
