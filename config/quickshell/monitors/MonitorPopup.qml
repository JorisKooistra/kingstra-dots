import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../"

Item {
    id: window

    // --- Responsive Scaling Logic ---
    Scaler {
        id: scaler
        currentWidth: Screen.width
    }
    
    // Helper function scoped to the root Item
    function s(val) { 
        return scaler.s(val); 
    }

    readonly property string monitorApplyScript: Quickshell.env("HOME") + "/.config/hypr/scripts/monitor-apply-save.sh"
    
    // -------------------------------------------------------------------------
    // COLORS (Dynamic Matugen Palette)
    // -------------------------------------------------------------------------
    MatugenColors { id: _theme }
    readonly property color base: _theme.base
    readonly property color mantle: _theme.mantle
    readonly property color crust: _theme.crust
    readonly property color text: _theme.text
    readonly property color subtext0: _theme.subtext0
    readonly property color overlay0: _theme.overlay0
    readonly property color surface0: _theme.surface0
    readonly property color surface1: _theme.surface1
    readonly property color surface2: _theme.surface2
    
    readonly property color mauve: _theme.mauve
    readonly property color blue: _theme.blue
    readonly property color pink: _theme.pink
    readonly property color teal: _theme.teal
    readonly property color yellow: _theme.yellow
    readonly property color peach: _theme.peach
    readonly property color green: _theme.green
    readonly property color red: _theme.red
    readonly property color sapphire: _theme.sapphire

    // -------------------------------------------------------------------------
    // STATE & MATH
    // -------------------------------------------------------------------------
    property int activeEditIndex: 0
    // Virtual mapping scale (1920px -> 192 virtual units)
    property real uiScale: 0.10 
    
    // Wayland Absolute Anchor tracking
    property int originalLayoutOriginX: 0
    property int originalLayoutOriginY: 0

    ListModel {
        id: monitorsModel
    }

    // Logische maat van een scherm: pixels gedeeld door de schaal, en bij een
    // gekanteld scherm (transform 1/3/5/7) zijn breedte en hoogte gewisseld.
    function logW(m) {
        let turned = m.transform !== undefined && (m.transform % 2) === 1;
        return (turned ? m.resH : m.resW) / (m.sysScale > 0 ? m.sysScale : 1);
    }
    function logH(m) {
        let turned = m.transform !== undefined && (m.transform % 2) === 1;
        return (turned ? m.resW : m.resH) / (m.sysScale > 0 ? m.sysScale : 1);
    }

    // Hyprland accepteert alleen een schaal die het scherm in hele pixels
    // deelt (stappen van 1/120). Zoek de dichtstbijzijnde nette waarde, zodat
    // Hyprland niet zelf iets anders kiest dan wat je aanklikte.
    function cleanScale(w, h, wanted) {
        if (!(w > 0 && h > 0)) return wanted;
        let base = Math.round(wanted * 120);
        for (let d = 0; d <= 60; d++) {
            for (let sign = -1; sign <= 1; sign += 2) {
                let cand = (base + sign * d) / 120;
                if (cand < 0.5) continue;
                let lw = w / cand, lh = h / cand;
                if (Math.abs(lw - Math.round(lw)) < 0.01 && Math.abs(lh - Math.round(lh)) < 0.01)
                    return Math.round(cand * 1000000) / 1000000;
                if (d === 0) break;
            }
        }
        return wanted;
    }

    // Kanteling en spiegelen die al op een scherm staan, blijven bij Toepassen
    // bewaard (anders zette Super+O een gekanteld scherm weer liggend).
    function ruleExtras(m) {
        let out = "";
        // Ook 0 meesturen, zodat terugdraaien naar liggend echt bewaard wordt.
        if (m.transform !== undefined) out += ",transform," + m.transform;
        if (m.mirror !== undefined && m.mirror !== "") out += ",mirror," + m.mirror;
        return out;
    }

    readonly property var scaleChoices: [1.0, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]
    readonly property real activeScale: {
        if (monitorsModel.count === 0 || window.activeEditIndex >= monitorsModel.count) return 1.0;
        return monitorsModel.get(window.activeEditIndex).sysScale;
    }

    // Gekoppelde machine (kingstra koppel) als extra, versleepbaar "scherm".
    // Wordt nooit aan Hyprland doorgegeven; Toepassen zet alleen de kant.
    readonly property string koppelScript: Quickshell.env("HOME") + "/.local/bin/kingstra-koppel"
    property string koppelKant: ""
    readonly property bool activeIsRemote: monitorsModel.count > 0
        && window.activeEditIndex < monitorsModel.count
        && monitorsModel.get(window.activeEditIndex).remote === true

    Process {
        id: koppelReader
        command: ["sh", "-c", "cat \"$HOME/.config/kingstra/koppeling.json\" 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                let k = null;
                try { k = JSON.parse(this.text.trim()); } catch (e) { return; }
                if (!k || !k.host) return;
                let realCount = monitorsModel.count;
                if (realCount === 0) return;
                let minX = 999999, minY = 999999, maxX = -999999, maxY = -999999;
                for (let i = 0; i < realCount; i++) {
                    let m = monitorsModel.get(i);
                    let w = window.logW(m) * window.uiScale;
                    let h = window.logH(m) * window.uiScale;
                    minX = Math.min(minX, m.uiX); minY = Math.min(minY, m.uiY);
                    maxX = Math.max(maxX, m.uiX + w); maxY = Math.max(maxY, m.uiY + h);
                }
                let rw = k.scherm && k.scherm.breedte ? k.scherm.breedte : 1920;
                let rh = k.scherm && k.scherm.hoogte ? k.scherm.hoogte : 1200;
                let w = rw * window.uiScale, h = rh * window.uiScale;
                let kant = String(k.kant || "links");
                let x = minX - w, y = minY;
                if (kant === "rechts") { x = maxX; y = minY; }
                else if (kant === "boven") { x = minX; y = minY - h; }
                else if (kant === "onder") { x = minX; y = maxY; }
                window.koppelKant = kant;
                let label = String(k.label || k.host);
                monitorsModel.append({
                    name: label === "pc" ? "PC" : label.charAt(0).toUpperCase() + label.slice(1),
                    resW: rw, resH: rh, sysScale: 1.0, rate: "0", transform: 0, mirror: "",
                    uiX: x, uiY: y, remote: true
                });
            }
        }
    }
    
    property color selectedResAccent: window.mauve
    property color selectedRateAccent: window.blue

    property real currentSimW: monitorsModel.count > 0 ? monitorsModel.get(0).resW : 1920
    property real currentSimH: monitorsModel.count > 0 ? monitorsModel.get(0).resH : 1080

    property real globalOrbitAngle: 0
    NumberAnimation on globalOrbitAngle {
        from: 0
        to: Math.PI * 2
        duration: 90000
        loops: Animation.Infinite
        running: true
    }
    
    // -------------------------------------------------------------------------
    // FLUID STARTUP ANIMATIONS 
    // -------------------------------------------------------------------------
    property real introProgress: 0.0
    property real monitorScale: 0.85
    property real uiYOffset: window.s(25)
    property real screenLight: 0.0

    Component.onCompleted: startupAnim.start()

    // Ingekort (was tot 1,8 s): het paneel staat na ~260 ms, de inhoud volgt
    // nu binnen een halve seconde en respecteert de animatiesnelheid.
    ParallelAnimation {
        id: startupAnim
        NumberAnimation { target: window; property: "introProgress"; from: 0.0; to: 1.0; duration: ThemeConfig.duration(360); easing.type: Easing.OutQuint }
        NumberAnimation { target: window; property: "monitorScale"; from: 0.85; to: 1.0; duration: ThemeConfig.duration(440); easing.type: Easing.OutQuint }
        NumberAnimation { target: window; property: "uiYOffset"; from: window.s(25); to: 0; duration: ThemeConfig.duration(480); easing.type: Easing.OutQuint }
        NumberAnimation { target: window; property: "screenLight"; from: 0.0; to: 1.0; duration: ThemeConfig.duration(520); easing.type: Easing.InOutQuad }
    }
    property bool applyHovered: false
    property bool applyPressed: false

    onActiveEditIndexChanged: {
        menuTransitionAnim.restart();
    }

    // -------------------------------------------------------------------------
    // MATHEMATICAL PERIMETER GLUE (Virtual Coordinates - Do not scale)
    // -------------------------------------------------------------------------
    function isOverlapping(ax, ay, aw, ah, bx, by, bw, bh) {
        return ax < bx + bw && ax + aw > bx && ay < by + bh && ay + ah > by;
    }

    function isOverlappingAny(x, y, w, h, skipIdx) {
        for (let i = 0; i < monitorsModel.count; i++) {
            if (i === skipIdx) continue;
            let m = monitorsModel.get(i);
            let mW = window.logW(m) * window.uiScale;
            let mH = window.logH(m) * window.uiScale;
            if (isOverlapping(x, y, w, h, m.uiX, m.uiY, mW, mH)) return true;
        }
        return false;
    }

    function getPerimeterSnap(pX, pY, sX, sY, sW, sH, mW, mH, snapT) {
        let edges = [
            { x1: sX - mW, x2: sX + sW, y1: sY - mH, y2: sY - mH }, // Top Edge
            { x1: sX - mW, x2: sX + sW, y1: sY + sH, y2: sY + sH }, // Bottom Edge
            { x1: sX - mW, x2: sX - mW, y1: sY - mH, y2: sY + sH }, // Left Edge
            { x1: sX + sW, x2: sX + sW, y1: sY - mH, y2: sY + sH }  // Right Edge
        ];

        let bestX = pX;
        let bestY = pY;
        let minDist = 999999;

        for (let i = 0; i < 4; i++) {
            let e = edges[i];
            
            let cx = Math.max(e.x1, Math.min(pX, e.x2));
            let cy = Math.max(e.y1, Math.min(pY, e.y2));

            if (Math.abs(cx - sX) < snapT) cx = sX;
            if (Math.abs(cx - (sX + sW - mW)) < snapT) cx = sX + sW - mW;
            if (Math.abs(cx - (sX + sW/2 - mW/2)) < snapT) cx = sX + sW/2 - mW/2;
            
            if (Math.abs(cy - sY) < snapT) cy = sY;
            if (Math.abs(cy - (sY + sH - mH)) < snapT) cy = sY + sH - mH;
            if (Math.abs(cy - (sY + sH/2 - mH/2)) < snapT) cy = sY + sH/2 - mH/2;

            let dist = Math.hypot(pX - cx, pY - cy);
            if (dist < minDist) {
                minDist = dist;
                bestX = cx;
                bestY = cy;
            }
        }
        return { x: bestX, y: bestY };
    }

    function forceLayoutUpdate() {
        if (monitorsModel.count < 2) return;
        
        let mIdx = window.activeEditIndex;
        let mModel = monitorsModel.get(mIdx);
        let mW = window.logW(mModel) * window.uiScale;
        let mH = window.logH(mModel) * window.uiScale;

        let bestX = mModel.uiX;
        let bestY = mModel.uiY;
        let bestDist = 999999;

        // Loop through ALL other monitors to find the closest valid snap
        for (let i = 0; i < monitorsModel.count; i++) {
            if (i === mIdx) continue;
            let sModel = monitorsModel.get(i);
            let sW = window.logW(sModel) * window.uiScale;
            let sH = window.logH(sModel) * window.uiScale;
            
            let snapped = window.getPerimeterSnap(
                mModel.uiX, mModel.uiY,
                sModel.uiX, sModel.uiY,
                sW, sH, mW, mH, 20
            );
            
            let dist = Math.hypot(snapped.x - mModel.uiX, snapped.y - mModel.uiY);
            if (dist < bestDist) {
                bestDist = dist;
                bestX = snapped.x;
                bestY = snapped.y;
            }
        }

        monitorsModel.setProperty(mIdx, "uiX", bestX);
        monitorsModel.setProperty(mIdx, "uiY", bestY);
    }

    Timer {
        id: delayedLayoutUpdate
        interval: 10
        running: false
        repeat: false
        onTriggered: window.forceLayoutUpdate()
    }

    // -------------------------------------------------------------------------
    // NATIVE SYSTEM PROCESSES 
    // -------------------------------------------------------------------------
    Process {
        id: displayPoller
        command: ["hyprctl", "monitors", "-j"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let data = JSON.parse(this.text.trim());
                    monitorsModel.clear();
                    
                    let minX = 999999, minY = 999999;

                    for (let i = 0; i < data.length; i++) {
                        if (data[i].x < minX) minX = data[i].x;
                        if (data[i].y < minY) minY = data[i].y;
                    }

                    window.originalLayoutOriginX = minX !== 999999 ? minX : 0;
                    window.originalLayoutOriginY = minY !== 999999 ? minY : 0;

                    for (let i = 0; i < data.length; i++) {
                        let scl = data[i].scale !== undefined ? data[i].scale : 1.0;
                        let normalizedX = (data[i].x - minX) * window.uiScale;
                        let normalizedY = (data[i].y - minY) * window.uiScale;

                        monitorsModel.append({
                            name: data[i].name,
                            resW: data[i].width,
                            resH: data[i].height,
                            sysScale: scl,
                            transform: data[i].transform !== undefined ? data[i].transform : 0,
                            mirror: (data[i].mirrorOf && data[i].mirrorOf !== "none") ? String(data[i].mirrorOf) : "",
                            rate: Math.round(data[i].refreshRate).toString(),
                            uiX: normalizedX,
                            uiY: normalizedY,
                            remote: false
                        });

                        if (data[i].focused) window.activeEditIndex = i;
                    }
                    
                    window.forceLayoutUpdate();
                    koppelReader.running = true;
                } catch(e) {}
            }
        }
    }

    // -------------------------------------------------------------------------
    // UI LAYOUT
    // -------------------------------------------------------------------------
    Item {
        anchors.fill: parent
        scale: 0.95 + (0.05 * window.introProgress)
        opacity: window.introProgress

        Rectangle {
            anchors.fill: parent
            radius: window.s(30)
            color: "transparent"
            border.width: 0
            clip: true

            Rectangle {
                width: parent.width * 0.8
                height: width
                radius: width / 2
                x: (parent.width / 2 - width / 2) + Math.cos(window.globalOrbitAngle * 2) * window.s(150)
                y: (parent.height / 2 - height / 2) + Math.sin(window.globalOrbitAngle * 2) * window.s(100)
                opacity: 0.04
                color: window.selectedResAccent
                Behavior on color { ColorAnimation { duration: ThemeConfig.duration(1000) } }
            }
            Rectangle {
                width: parent.width * 0.9
                height: width
                radius: width / 2
                x: (parent.width / 2 - width / 2) + Math.sin(window.globalOrbitAngle * 1.5) * window.s(-150)
                y: (parent.height / 2 - height / 2) + Math.cos(window.globalOrbitAngle * 1.5) * window.s(-100)
                opacity: 0.04
                color: window.selectedRateAccent
                Behavior on color { ColorAnimation { duration: ThemeConfig.duration(1000) } }
            }

            // ==========================================
            // LEFT SIDE VISUAL AREA
            // ==========================================
            Item {
                id: leftVisualArea
                width: window.s(380)
                height: window.s(300)
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: window.s(20)

                // --------------------------------------------------
                // MODE 1: SINGLE MONITOR
                // --------------------------------------------------
                Item {
                    anchors.fill: parent
                    visible: monitorsModel.count === 1

                    Item {
                        id: singleMonitorZoom
                        anchors.centerIn: parent
                        width: window.s(380)
                        height: window.s(280)
                        
                        property real baseScale: Math.min(1.0, 2200 / window.currentSimW)
                        scale: baseScale * window.monitorScale
                        opacity: window.introProgress
                        Behavior on baseScale { NumberAnimation { duration: ThemeConfig.duration(600); easing.type: Easing.OutQuint } }

                        Rectangle {
                            id: deskSurface
                            width: window.s(1000)
                            height: window.s(14)
                            radius: window.s(6)
                            anchors.top: standBase.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: window.mantle
                            border.color: window.surface0
                            border.width: 1

                            Rectangle { 
                                width: window.s(24)
                                height: window.s(350)
                                radius: window.s(4)
                                color: window.crust
                                anchors.top: parent.bottom
                                anchors.topMargin: window.s(-5)
                                anchors.left: parent.left
                                anchors.leftMargin: window.s(100)
                                z: -1 
                            }
                            Rectangle { 
                                width: window.s(24)
                                height: window.s(350)
                                radius: window.s(4)
                                color: window.crust
                                anchors.top: parent.bottom
                                anchors.topMargin: window.s(-5)
                                anchors.right: parent.right
                                anchors.rightMargin: window.s(100)
                                z: -1 
                            }
                        }

                        Rectangle {
                            id: standBase
                            width: window.s(130)
                            height: window.s(8)
                            radius: window.s(4)
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: window.s(20)
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: window.surface1
                        }
                        
                        Rectangle {
                            id: standNeck
                            width: window.s(34)
                            height: window.s(70)
                            anchors.bottom: standBase.top
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: window.surface0
                            Rectangle { 
                                width: window.s(10)
                                height: window.s(30)
                                radius: window.s(5)
                                anchors.centerIn: parent
                                color: window.base 
                            }
                        }

                        Rectangle {
                            id: screenBezel
                            width: window.s(140) + (window.s(180) * (window.currentSimW / 1920))
                            height: window.s(90) + (window.s(90) * (window.currentSimH / 1080))
                            anchors.bottom: standNeck.top
                            anchors.bottomMargin: window.s(-10)
                            anchors.horizontalCenter: parent.horizontalCenter
                            radius: window.s(12)
                            color: window.crust
                            border.color: window.surface2
                            border.width: window.s(2)
                            
                            Behavior on width { NumberAnimation { duration: ThemeConfig.duration(600); easing.type: Easing.OutQuint } }
                            Behavior on height { NumberAnimation { duration: ThemeConfig.duration(600); easing.type: Easing.OutQuint } }

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: window.s(10)
                                radius: window.s(6)
                                color: window.surface0
                                clip: true

                                Rectangle {
                                    anchors.fill: parent
                                    color: "transparent"
                                    opacity: window.screenLight
                                    
                                    gradient: Gradient {
                                        orientation: Gradient.Vertical
                                        GradientStop { 
                                            position: 0.0
                                            color: Qt.tint(window.surface0, Qt.alpha(window.selectedResAccent, 0.15))
                                            Behavior on color { ColorAnimation { duration: ThemeConfig.duration(400) } } 
                                        }
                                        GradientStop { 
                                            position: 1.0
                                            color: Qt.tint(window.surface0, Qt.alpha(window.selectedRateAccent, 0.1))
                                            Behavior on color { ColorAnimation { duration: ThemeConfig.duration(400) } } 
                                        }
                                    }
                                    
                                    Grid { 
                                        anchors.centerIn: parent
                                        rows: 10
                                        columns: 15
                                        spacing: window.s(20)
                                        Repeater { 
                                            model: 150
                                            Rectangle { width: window.s(2); height: window.s(2); radius: window.s(1); color: Qt.alpha(window.text, 0.1) } 
                                        } 
                                    }

                                    Item {
                                        anchors.centerIn: parent
                                        scale: 1.0 / singleMonitorZoom.scale
                                        
                                        ColumnLayout {
                                            anchors.centerIn: parent
                                            spacing: window.s(4)
                                            Text { 
                                                Layout.alignment: Qt.AlignHCenter
                                                font.family: ThemeConfig.iconFont
                                                font.pixelSize: window.s(38)
                                                color: window.selectedResAccent
                                                text: "󰍹"
                                                Behavior on color { ColorAnimation { duration: ThemeConfig.duration(400) } } 
                                            }
                                            Text { 
                                                Layout.alignment: Qt.AlignHCenter
                                                font.family: ThemeConfig.textFont
                                                font.weight: Font.Bold
                                                font.pixelSize: window.s(16)
                                                color: window.text
                                                text: monitorsModel.count > 0 ? monitorsModel.get(0).name : "Unknown" 
                                            }
                                            Text { 
                                                Layout.alignment: Qt.AlignHCenter
                                                font.family: ThemeConfig.textFont
                                                font.pixelSize: window.s(12)
                                                color: window.subtext0
                                                text: window.currentSimW + "x" + window.currentSimH + " @ " + (monitorsModel.count > 0 ? monitorsModel.get(0).rate : "60") + "Hz · " + Math.round(window.activeScale * 100) + "%" 
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // --------------------------------------------------
                // MODE 2: MULTI-MONITOR (3+ Supported)
                // --------------------------------------------------
                Item {
                    anchors.fill: parent
                    visible: monitorsModel.count > 1

                    Item {
                        id: multiMonitorView
                        width: window.s(380)
                        height: window.s(280)
                        anchors.centerIn: parent
                        clip: true 

                        Grid {
                            anchors.centerIn: parent
                            rows: 25
                            columns: 34
                            spacing: window.s(18)
                            Repeater { 
                                model: 850
                                Rectangle { width: window.s(2); height: window.s(2); radius: window.s(1); color: Qt.alpha(window.text, 0.1) } 
                            }
                        }

                        // Target Scale computes virtual bounds -> Maps to scaled physical layout
                        property real targetScale: {
                            if (monitorsModel.count < 2) return 1.0;
                            let minX = 999999, minY = 999999, maxX = -999999, maxY = -999999;
                            
                            for (let i = 0; i < monitorsModel.count; i++) {
                                let m = monitorsModel.get(i);
                                let w = window.logW(m) * window.uiScale;
                                let h = window.logH(m) * window.uiScale;
                                
                                minX = Math.min(minX, m.uiX);
                                minY = Math.min(minY, m.uiY);
                                maxX = Math.max(maxX, m.uiX + w);
                                maxY = Math.max(maxY, m.uiY + h);
                            }
                            
                            let requiredW = (maxX - minX) + 80;
                            let requiredH = (maxY - minY) + 80;
                            
                            return Math.min(1.8 * scaler.baseScale, Math.min(window.s(340) / requiredW, window.s(240) / requiredH));
                        }

                        property real offsetX: {
                            if (monitorsModel.count < 2) return 0;
                            let minX = 999999, maxX = -999999;
                            
                            for (let i = 0; i < monitorsModel.count; i++) {
                                let m = monitorsModel.get(i);
                                let w = window.logW(m) * window.uiScale;
                                
                                minX = Math.min(minX, m.uiX);
                                maxX = Math.max(maxX, m.uiX + w);
                            }
                            
                            let centerX = minX + (maxX - minX) / 2;
                            return window.s(190) - (centerX * targetScale);
                        }

                        property real offsetY: {
                            if (monitorsModel.count < 2) return 0;
                            let minY = 999999, maxY = -999999;
                            
                            for (let i = 0; i < monitorsModel.count; i++) {
                                let m = monitorsModel.get(i);
                                let h = window.logH(m) * window.uiScale;
                                
                                minY = Math.min(minY, m.uiY);
                                maxY = Math.max(maxY, m.uiY + h);
                            }
                            
                            let centerY = minY + (maxY - minY) / 2;
                            return window.s(140) - (centerY * targetScale);
                        }

                        Item {
                            id: transformNode
                            x: multiMonitorView.offsetX
                            y: multiMonitorView.offsetY
                            scale: multiMonitorView.targetScale
                            transformOrigin: Item.TopLeft

                            Behavior on x { NumberAnimation { duration: ThemeConfig.duration(400); easing.type: Easing.OutQuint } }
                            Behavior on y { NumberAnimation { duration: ThemeConfig.duration(400); easing.type: Easing.OutQuint } }
                            Behavior on scale { NumberAnimation { duration: ThemeConfig.duration(400); easing.type: Easing.OutQuint } }

                            Repeater {
                                id: monitorRepeater
                                model: monitorsModel

                                // NOTE: The items inside the transform node remain strictly virtual
                                Item {
                                    property bool isActive: window.activeEditIndex === index

                                    // THE VISIBLE SNAPPED MONITOR CARD
                                    Rectangle {
                                        id: monitorCard
                                        x: model.uiX
                                        y: model.uiY
                                        
                                        width: window.logW(model) * window.uiScale
                                        height: window.logH(model) * window.uiScale
                                        
                                        radius: 8
                                        color: isActive ? window.surface1 : window.crust
                                        border.color: isActive ? window.selectedResAccent : window.surface2
                                        border.width: isActive ? 2 : 1
                                        z: isActive ? 5 : 0

                                        Behavior on x { NumberAnimation { duration: ThemeConfig.duration(300); easing.type: Easing.OutQuint } }
                                        Behavior on y { NumberAnimation { duration: ThemeConfig.duration(300); easing.type: Easing.OutQuint } }
                                        
                                        Behavior on border.color { ColorAnimation { duration: ThemeConfig.duration(300) } }
                                        Behavior on color { ColorAnimation { duration: ThemeConfig.duration(300) } }
                                        Behavior on width { NumberAnimation { duration: ThemeConfig.duration(400); easing.type: Easing.OutQuint } }
                                        Behavior on height { NumberAnimation { duration: ThemeConfig.duration(400); easing.type: Easing.OutQuint } }

                                        Item {
                                            anchors.centerIn: parent
                                            width: 110
                                            height: 80
                                            
                                            property real idealScale: Math.min(1.2, parent.width / 110, parent.height / 80) / transformNode.scale
                                            property real maxPhysicalScale: Math.min((parent.width * 0.9) / width, (parent.height * 0.9) / height)
                                            scale: Math.min(idealScale, maxPhysicalScale)
                                            
                                            ColumnLayout {
                                                anchors.centerIn: parent
                                                spacing: 2
                                                Text { 
                                                    Layout.alignment: Qt.AlignHCenter
                                                    font.family: ThemeConfig.iconFont
                                                    font.pixelSize: 32
                                                    color: isActive ? window.selectedResAccent : window.text
                                                    text: model.remote ? "󰌢" : "󰍹"
                                                    Behavior on color { ColorAnimation { duration: ThemeConfig.duration(300) } } 
                                                }
                                                Text { 
                                                    Layout.alignment: Qt.AlignHCenter
                                                    font.family: ThemeConfig.textFont
                                                    font.weight: Font.Black
                                                    font.pixelSize: 13
                                                    color: window.text
                                                    text: model.name 
                                                }
                                                Text { 
                                                    Layout.alignment: Qt.AlignHCenter
                                                    font.family: ThemeConfig.textFont
                                                    font.pixelSize: 10
                                                    color: window.subtext0
                                                    text: model.remote ? "gekoppeld · sleep om te verplaatsen" : model.resW + "x" + model.resH + " @ " + model.rate + "Hz · " + Math.round(model.sysScale * 100) + "%" 
                                                }
                                            }
                                        }
                                    }

                                    // THE INVISIBLE GHOST DRAGGER
                                    Item {
                                        id: ghostDrag
                                        x: model.uiX
                                        y: model.uiY
                                        width: monitorCard.width
                                        height: monitorCard.height
                                        z: isActive ? 10 : 1

                                        MouseArea {
                                            id: ghostMa
                                            anchors.fill: parent
                                            drag.target: ghostDrag
                                            drag.axis: Drag.XAndYAxis
                                            
                                            onPressed: {
                                                window.activeEditIndex = index;
                                                ghostDrag.x = model.uiX;
                                                ghostDrag.y = model.uiY;
                                            }

                                            onPositionChanged: {
                                                if (drag.active && monitorsModel.count >= 2) {
                                                    let mW = monitorCard.width;
                                                    let mH = monitorCard.height;

                                                    // Compute boundary limits dynamically against ALL other monitors
                                                    let padding = 40;
                                                    let boundMinX = 999999, boundMinY = 999999;
                                                    let boundMaxX = -999999, boundMaxY = -999999;
                                                    
                                                    for (let j = 0; j < monitorsModel.count; j++) {
                                                        if (j === index) continue;
                                                        let sModel = monitorsModel.get(j);
                                                        let sW = window.logW(sModel) * window.uiScale;
                                                        let sH = window.logH(sModel) * window.uiScale;
                                                        
                                                        boundMinX = Math.min(boundMinX, sModel.uiX - mW - padding);
                                                        boundMinY = Math.min(boundMinY, sModel.uiY - mH - padding);
                                                        boundMaxX = Math.max(boundMaxX, sModel.uiX + sW + padding);
                                                        boundMaxY = Math.max(boundMaxY, sModel.uiY + sH + padding);
                                                    }

                                                    ghostDrag.x = Math.max(boundMinX, Math.min(ghostDrag.x, boundMaxX));
                                                    ghostDrag.y = Math.max(boundMinY, Math.min(ghostDrag.y, boundMaxY));

                                                    // Snap to the nearest perimeter of ANY other monitor
                                                    let bestX = ghostDrag.x;
                                                    let bestY = ghostDrag.y;
                                                    let bestDist = 999999;
                                                    
                                                    for (let j = 0; j < monitorsModel.count; j++) {
                                                        if (j === index) continue;
                                                        let sModel = monitorsModel.get(j);
                                                        let sW = window.logW(sModel) * window.uiScale;
                                                        let sH = window.logH(sModel) * window.uiScale;
                                                        
                                                        let snapped = window.getPerimeterSnap(
                                                            ghostDrag.x, ghostDrag.y,
                                                            sModel.uiX, sModel.uiY,
                                                            sW, sH, mW, mH, 20
                                                        );
                                                        
                                                        let dist = Math.hypot(ghostDrag.x - snapped.x, ghostDrag.y - snapped.y);
                                                        if (dist < bestDist) {
                                                            bestDist = dist;
                                                            bestX = snapped.x;
                                                            bestY = snapped.y;
                                                        }
                                                    }

                                                    if (!window.isOverlappingAny(bestX, bestY, mW, mH, index)) {
                                                        monitorsModel.setProperty(index, "uiX", bestX);
                                                        monitorsModel.setProperty(index, "uiY", bestY);
                                                    }
                                                }
                                            }

                                            onReleased: {
                                                ghostDrag.x = model.uiX;
                                                ghostDrag.y = model.uiY;
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ==========================================
            // INTERACTIVE SELECTION GRIDS
            // ==========================================
            Item {
                anchors.left: leftVisualArea.right
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter 
                anchors.leftMargin: window.s(10)
                anchors.rightMargin: window.s(30)
                height: window.s(390)

                opacity: window.introProgress
                transform: Translate { y: window.uiYOffset }

                SequentialAnimation {
                    id: menuTransitionAnim
                    ParallelAnimation {
                        ScaleAnimator { 
                            target: rightSideContainer
                            from: 0.99
                            to: 1.0
                            duration: 200
                            easing.type: Easing.OutSine 
                        }
                        NumberAnimation { 
                            target: highlightFlash
                            property: "opacity"
                            from: 0.05
                            to: 0.0
                            duration: 250
                            easing.type: Easing.OutQuad 
                        }
                    }
                }

                Rectangle {
                    id: highlightFlash
                    anchors.fill: rightSideContainer
                    anchors.margins: window.s(-10)
                    color: window.selectedResAccent
                    opacity: 0.0
                    radius: window.s(12)
                }

                ColumnLayout {
                    id: rightSideContainer
                    anchors.fill: parent
                    spacing: window.s(12)

                    // --- RESOLUTION CARDS SECTION ---
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: window.s(10)
                        rowSpacing: window.s(10)

                        Repeater {
                            model: [
                                { resW: 3840, resH: 2160, label: "4K",   accent: window.pink }, 
                                { resW: 2560, resH: 1440, label: "QHD",  accent: window.mauve },
                                { resW: 1920, resH: 1080, label: "FHD",  accent: window.blue },
                                { resW: 1600, resH: 900,  label: "HD+",  accent: window.teal }, 
                                { resW: 1366, resH: 768,  label: "WXGA", accent: window.yellow }, 
                                { resW: 1280, resH: 720,  label: "HD",   accent: window.peach }, 
                                { resW: 1024, resH: 768,  label: "XGA",  accent: window.green }, 
                                { resW: 800,  resH: 600,  label: "SVGA", accent: window.red } 
                            ]

                            delegate: Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: window.s(48)
                                radius: window.s(12)
                                
                                property bool isSel: {
                                    if (monitorsModel.count === 0) return false;
                                    let activeMon = monitorsModel.get(window.activeEditIndex);
                                    return activeMon.resW === modelData.resW && activeMon.resH === modelData.resH;
                                }
                                property color accentColor: modelData.accent
                                
                                color: isSel ? Qt.alpha(accentColor, 0.15) : (resMa.containsMouse ? window.surface0 : window.mantle)
                                border.color: isSel ? accentColor : (resMa.containsMouse ? window.surface1 : "transparent")
                                border.width: isSel ? 2 : 1
                                
                                Behavior on color { ColorAnimation { duration: ThemeConfig.duration(200) } }
                                Behavior on border.color { ColorAnimation { duration: ThemeConfig.duration(200) } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: window.s(12)
                                    spacing: window.s(8)
                                    
                                    Text { 
                                        font.family: ThemeConfig.textFont
                                        font.weight: isSel ? Font.Black : Font.Bold
                                        font.pixelSize: window.s(16)
                                        color: isSel ? accentColor : window.text
                                        text: modelData.label
                                        Behavior on color { ColorAnimation { duration: ThemeConfig.duration(200) } } 
                                    }
                                    
                                    Item { Layout.fillWidth: true } 
                                    
                                    Text { 
                                        font.family: ThemeConfig.textFont
                                        font.pixelSize: window.s(12)
                                        color: isSel ? window.text : window.overlay0
                                        text: modelData.resW + "x" + modelData.resH
                                        Behavior on color { ColorAnimation { duration: ThemeConfig.duration(200) } } 
                                    }
                                }

                                scale: resMa.pressed ? 0.96 : 1.0
                                Behavior on scale { NumberAnimation { duration: ThemeConfig.duration(150); easing.type: Easing.OutSine } }

                                MouseArea {
                                    id: resMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (monitorsModel.count > 0 && !window.activeIsRemote) {
                                            window.selectedResAccent = accentColor;
                                            monitorsModel.setProperty(window.activeEditIndex, "resW", modelData.resW);
                                            monitorsModel.setProperty(window.activeEditIndex, "resH", modelData.resH);
                                            monitorsModel.setProperty(window.activeEditIndex, "sysScale",
                                                window.cleanScale(modelData.resW, modelData.resH, window.activeScale));
                                            delayedLayoutUpdate.restart();
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // --- SCHAAL (ZOOM) PER SCHERM ---
                    // Groter = alles (tekst, vensters, bar) groter op dit scherm.
                    // Handig op een groot presentatiebord of tv.
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: window.s(4)
                        spacing: window.s(6)

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: window.s(4)
                            spacing: window.s(6)
                            Text {
                                font.family: ThemeConfig.iconFont
                                font.pixelSize: window.s(14)
                                color: window.selectedResAccent
                                text: "󰍉"
                                Behavior on color { ColorAnimation { duration: ThemeConfig.duration(200) } }
                            }
                            Text {
                                font.family: ThemeConfig.textFont
                                font.weight: Font.Bold
                                font.pixelSize: window.s(13)
                                color: window.text
                                text: "Schaal"
                            }
                            Text {
                                Layout.fillWidth: true
                                font.family: ThemeConfig.textFont
                                font.pixelSize: window.s(11)
                                color: window.overlay0
                                elide: Text.ElideRight
                                text: window.activeIsRemote ? "niet voor een gekoppelde machine"
                                    : "groter = beter leesbaar op een groot scherm"
                            }

                            // Draaien: liggend (0°) of staand (90°/270°) en ondersteboven
                            // (180°). Elke klik draait een kwartslag verder; Toepassen
                            // bewaart het als transform in monitors-local.lua.
                            Rectangle {
                                id: rotateChip
                                readonly property int curT: (monitorsModel.count > 0 && window.activeEditIndex < monitorsModel.count)
                                    ? (monitorsModel.get(window.activeEditIndex).transform || 0) : 0
                                readonly property bool turned: (curT % 4) % 2 === 1
                                Layout.preferredHeight: window.s(26)
                                Layout.preferredWidth: rotateRow.implicitWidth + window.s(16)
                                radius: window.s(8)
                                opacity: window.activeIsRemote ? 0.4 : 1.0
                                color: turned ? Qt.alpha(window.selectedResAccent, 0.15) : (rotateMa.containsMouse ? window.surface0 : window.mantle)
                                border.color: turned ? window.selectedResAccent : (rotateMa.containsMouse ? window.surface1 : "transparent")
                                border.width: 1
                                Behavior on color { ColorAnimation { duration: ThemeConfig.duration(200) } }

                                RowLayout {
                                    id: rotateRow
                                    anchors.centerIn: parent
                                    spacing: window.s(4)
                                    Text {
                                        font.family: ThemeConfig.iconFont
                                        font.pixelSize: window.s(13)
                                        color: rotateChip.turned ? window.selectedResAccent : window.text
                                        text: "󰑥"
                                    }
                                    Text {
                                        font.family: ThemeConfig.textFont
                                        font.weight: Font.Bold
                                        font.pixelSize: window.s(11)
                                        color: rotateChip.turned ? window.selectedResAccent : window.text
                                        text: (rotateChip.turned ? "Staand " : "Liggend ") + ((rotateChip.curT % 4) * 90) + "°"
                                    }
                                }

                                scale: rotateMa.pressed ? 0.94 : 1.0
                                Behavior on scale { NumberAnimation { duration: ThemeConfig.duration(150); easing.type: Easing.OutSine } }

                                MouseArea {
                                    id: rotateMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (monitorsModel.count === 0 || window.activeIsRemote) return;
                                        let t = rotateChip.curT;
                                        // Gespiegelde varianten (4-7) blijven gespiegeld.
                                        let next = (t >= 4 ? 4 : 0) + ((t % 4) + 1) % 4;
                                        monitorsModel.setProperty(window.activeEditIndex, "transform", next);
                                        delayedLayoutUpdate.restart();
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: window.s(6)

                            Repeater {
                                model: window.scaleChoices

                                delegate: Rectangle {
                                    id: scaleChip
                                    readonly property var activeMon: (monitorsModel.count > 0 && window.activeEditIndex < monitorsModel.count)
                                        ? monitorsModel.get(window.activeEditIndex) : null
                                    readonly property real realScale: activeMon
                                        ? window.cleanScale(activeMon.resW, activeMon.resH, modelData) : modelData
                                    readonly property bool isSel: activeMon !== null
                                        && Math.abs(window.activeScale - realScale) < 0.02
                                    property color accentColor: window.selectedResAccent

                                    Layout.fillWidth: true
                                    Layout.preferredHeight: window.s(36)
                                    radius: window.s(10)
                                    opacity: window.activeIsRemote ? 0.4 : 1.0
                                    color: isSel ? Qt.alpha(accentColor, 0.15) : (scaleChipMa.containsMouse ? window.surface0 : window.mantle)
                                    border.color: isSel ? accentColor : (scaleChipMa.containsMouse ? window.surface1 : "transparent")
                                    border.width: isSel ? 2 : 1

                                    Behavior on color { ColorAnimation { duration: ThemeConfig.duration(200) } }
                                    Behavior on border.color { ColorAnimation { duration: ThemeConfig.duration(200) } }

                                    Text {
                                        anchors.centerIn: parent
                                        font.family: ThemeConfig.textFont
                                        font.weight: scaleChip.isSel ? Font.Black : Font.Bold
                                        font.pixelSize: window.s(12)
                                        color: scaleChip.isSel ? scaleChip.accentColor : window.text
                                        text: Math.round(scaleChip.realScale * 100) + "%"
                                        Behavior on color { ColorAnimation { duration: ThemeConfig.duration(200) } }
                                    }

                                    scale: scaleChipMa.pressed ? 0.94 : 1.0
                                    Behavior on scale { NumberAnimation { duration: ThemeConfig.duration(150); easing.type: Easing.OutSine } }

                                    MouseArea {
                                        id: scaleChipMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (scaleChip.activeMon === null || window.activeIsRemote) return;
                                            monitorsModel.setProperty(window.activeEditIndex, "sysScale", scaleChip.realScale);
                                            delayedLayoutUpdate.restart();
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Item { Layout.preferredHeight: window.s(8) } 

                    // --- REFRESH RATE SLIDER SECTION ---
                    Item {
                        id: sliderContainer
                        Layout.fillWidth: true
                        Layout.preferredHeight: window.s(50)
                        Layout.leftMargin: window.s(10)
                        Layout.rightMargin: window.s(10)
                        
                        property var rates: [60, 75, 100, 120, 144, 165, 180, 240, 360]
                        property var rateColors: [window.red, window.mauve, window.blue, window.sapphire, window.teal, window.pink, window.yellow, window.green, window.peach]
                        
                        property int currentIndex: {
                            if (monitorsModel.count === 0) return 0;
                            let currentVal = parseInt(monitorsModel.get(window.activeEditIndex).rate) || 60;
                            let closestIdx = 0;
                            let minDiff = 9999;
                            for (let i = 0; i < rates.length; i++) {
                                let diff = Math.abs(rates[i] - currentVal);
                                if (diff < minDiff) { 
                                    minDiff = diff; 
                                    closestIdx = i; 
                                }
                            }
                            return closestIdx;
                        }

                        property real visualPct: currentIndex / (rates.length - 1)

                        onCurrentIndexChanged: { 
                            if (!sliderMa.pressed) visualPct = currentIndex / (rates.length - 1); 
                        }

                        Rectangle {
                            id: track
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: window.s(-10)
                            height: window.s(12)
                            radius: window.s(6)
                            color: window.mantle
                            border.color: window.crust
                            border.width: 1
                            
                            Rectangle { 
                                width: Math.max(knob.width, knob.x + knob.width / 2)
                                height: parent.height
                                radius: parent.radius
                                color: window.selectedRateAccent
                                Behavior on color { ColorAnimation { duration: ThemeConfig.duration(200) } } 
                            }
                        }

                        Repeater {
                            model: sliderContainer.rates.length
                            Item {
                                x: (index / (sliderContainer.rates.length - 1)) * track.width
                                y: track.y + window.s(20)
                                
                                Text { 
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: sliderContainer.rates[index]
                                    font.family: ThemeConfig.textFont
                                    font.pixelSize: window.s(13)
                                    font.weight: sliderContainer.currentIndex === index ? Font.Bold : Font.Normal
                                    color: sliderContainer.currentIndex === index ? window.selectedRateAccent : window.overlay0
                                    Behavior on color { ColorAnimation { duration: ThemeConfig.duration(200) } } 
                                }
                            }
                        }

                        Rectangle {
                            id: knob
                            width: window.s(24)
                            height: window.s(24)
                            radius: window.s(12)
                            color: sliderMa.containsPress ? window.selectedRateAccent : window.text
                            anchors.verticalCenter: track.verticalCenter
                            x: (sliderContainer.visualPct * track.width) - width / 2
                            
                            Behavior on x { 
                                enabled: !sliderMa.pressed
                                NumberAnimation { duration: 250; easing.type: Easing.OutCubic } 
                            }
                            Behavior on color { ColorAnimation { duration: ThemeConfig.duration(150) } }
                            
                            border.width: sliderMa.containsMouse ? 4 : 0
                            border.color: Qt.alpha(window.selectedRateAccent, 0.3)
                            Behavior on border.width { NumberAnimation { duration: ThemeConfig.duration(150) } }
                        }

                        MouseArea {
                            id: sliderMa
                            anchors.fill: parent
                            anchors.margins: window.s(-15)
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            function updateSelection(mouseX, snapToGrid) {
                                if (monitorsModel.count === 0 || window.activeIsRemote) return;
                                let pct = (mouseX - track.x) / track.width;
                                pct = Math.max(0, Math.min(1, pct));
                                let idx = Math.round(pct * (sliderContainer.rates.length - 1));
                                
                                if (snapToGrid) {
                                    sliderContainer.visualPct = idx / (sliderContainer.rates.length - 1);
                                } else {
                                    sliderContainer.visualPct = pct;
                                }

                                monitorsModel.setProperty(window.activeEditIndex, "rate", sliderContainer.rates[idx].toString());
                                window.selectedRateAccent = sliderContainer.rateColors[idx];
                            }

                            onPressed: (mouse) => updateSelection(mouse.x, false)
                            onPositionChanged: (mouse) => { if (pressed) updateSelection(mouse.x, false) }
                            onReleased: (mouse) => updateSelection(mouse.x, true)
                            onCanceled: () => sliderContainer.visualPct = sliderContainer.currentIndex / (sliderContainer.rates.length - 1)
                        }
                    }
                    
                    Item { Layout.fillHeight: true } 
                }
            }

            // ==========================================
            // FLOATING APPLY BUTTON 
            // ==========================================
            Item {
                id: applyButtonContainer
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                anchors.margins: window.s(30)
                width: window.s(170)
                height: window.s(50)
                
                opacity: window.introProgress
                transform: Translate { y: window.uiYOffset }

                MultiEffect {
                    source: applyBtn
                    anchors.fill: applyBtn
                    shadowEnabled: true
                    shadowColor: window.selectedRateAccent
                    shadowBlur: window.applyHovered ? 1.2 : 0.6
                    shadowOpacity: window.applyHovered ? 0.6 : 0.2
                    shadowVerticalOffset: window.s(4)
                    z: -1
                    Behavior on shadowBlur { NumberAnimation { duration: ThemeConfig.duration(300) } } 
                    Behavior on shadowOpacity { NumberAnimation { duration: ThemeConfig.duration(300) } } 
                    Behavior on shadowColor { ColorAnimation { duration: ThemeConfig.duration(400) } }
                }

                Rectangle {
                    id: applyBtn
                    anchors.fill: parent
                    radius: window.s(25)
                    
                    gradient: Gradient { 
                        orientation: Gradient.Horizontal
                        GradientStop { 
                            position: 0.0
                            color: window.selectedResAccent
                            Behavior on color { ColorAnimation { duration: ThemeConfig.duration(400) } } 
                        } 
                        GradientStop { 
                            position: 1.0
                            color: window.selectedRateAccent
                            Behavior on color { ColorAnimation { duration: ThemeConfig.duration(400) } } 
                        } 
                    }
                    
                    scale: window.applyPressed ? 0.94 : (window.applyHovered ? 1.04 : 1.0)
                    Behavior on scale { NumberAnimation { duration: ThemeConfig.duration(300); easing.type: Easing.OutBack } }

                    Rectangle {
                        id: flashRect
                        anchors.fill: parent
                        radius: window.s(25)
                        color: window.text
                        opacity: 0.0
                        PropertyAnimation on opacity { 
                            id: applyFlashAnim
                            to: 0.0
                            duration: 400
                            easing.type: Easing.OutExpo 
                        }
                    }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: window.s(8)
                        
                        Text { 
                            font.family: ThemeConfig.iconFont
                            font.pixelSize: window.s(20)
                            color: window.crust
                            text: "󰸵" 
                        }
                        
                        Text { 
                            font.family: ThemeConfig.textFont
                            font.weight: Font.Black
                            font.pixelSize: window.s(14)
                            color: window.crust
                            text: monitorsModel.count > 1 ? "Apply All" : "Apply" 
                        }
                    }
                }

                MouseArea {
                    id: applyMa
                    anchors.fill: parent
                    z: 10
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    
                    onEntered: window.applyHovered = true
                    onExited: window.applyHovered = false
                    onPressed: window.applyPressed = true
                    onReleased: window.applyPressed = false
                    onCanceled: window.applyPressed = false

                    onClicked: {
                        flashRect.opacity = 0.8; 
                        applyFlashAnim.start();

                        if (monitorsModel.count === 0) return;

                        if (monitorsModel.count === 1) {
                            let mon = monitorsModel.get(0);
                            let monitorStr = mon.name + "," + mon.resW + "x" + mon.resH + "@" + mon.rate + ",0x0," + mon.sysScale + window.ruleExtras(mon);
                            Quickshell.execDetached([window.monitorApplyScript, monitorStr]);
                        } else {
                            let rects = [];
                            let remoteRect = null;
                            for (let i = 0; i < monitorsModel.count; i++) {
                                let m = monitorsModel.get(i);
                                if (m.remote === true) {
                                    remoteRect = { x: m.uiX / window.uiScale, y: m.uiY / window.uiScale,
                                                   w: m.resW, h: m.resH };
                                    continue;
                                }
                                let layoutW = Math.round(window.logW(m));
                                let layoutH = Math.round(window.logH(m));
                                let rawX = m.uiX / window.uiScale;
                                let rawY = m.uiY / window.uiScale;
                                rects.push({
                                    x: rawX, y: rawY, w: layoutW, h: layoutH, 
                                    resW: m.resW, resH: m.resH, name: m.name, 
                                    rate: m.rate, sysScale: m.sysScale, extras: window.ruleExtras(m)
                                });
                            }
                            
                            // Tight Snap Pass: Close tiny floating gaps between ANY adjacent monitors
                            function getTightSnap(pX, pY, sX, sY, sW, sH, mW, mH, t) {
                                let cx = pX; let cy = pY;
                                if (Math.abs(cx - (sX - mW)) < t) cx = sX - mW;
                                else if (Math.abs(cx - (sX + sW)) < t) cx = sX + sW;
                                else if (Math.abs(cx - sX) < t) cx = sX;
                                else if (Math.abs(cx - (sX + sW - mW)) < t) cx = sX + sW - mW;
                                else if (Math.abs(cx - (sX + sW/2 - mW/2)) < t) cx = sX + sW/2 - mW/2;
                                
                                if (Math.abs(cy - (sY - mH)) < t) cy = sY - mH;
                                else if (Math.abs(cy - (sY + sH)) < t) cy = sY + sH;
                                else if (Math.abs(cy - sY) < t) cy = sY;
                                else if (Math.abs(cy - (sY + sH - mH)) < t) cy = sY + sH - mH;
                                else if (Math.abs(cy - (sY + sH/2 - mH/2)) < t) cy = sY + sH/2 - mH/2;
                                
                                return {x: cx, y: cy};
                            }

                            for (let i = 1; i < rects.length; i++) {
                                let bestX = rects[i].x;
                                let bestY = rects[i].y;
                                let bestDist = 999999;
                                for (let j = 0; j < i; j++) {
                                    let r0 = rects[j];
                                    let snapped = getTightSnap(
                                        rects[i].x, rects[i].y,
                                        r0.x, r0.y,
                                        r0.w, r0.h, rects[i].w, rects[i].h, 25
                                    );
                                    let dist = Math.hypot(rects[i].x - snapped.x, rects[i].y - snapped.y);
                                    if (dist < bestDist) {
                                        bestDist = dist;
                                        bestX = Math.round(snapped.x);
                                        bestY = Math.round(snapped.y);
                                    }
                                }
                                rects[i].x = bestX;
                                rects[i].y = bestY;
                            }

                            // CORE HYPRLAND FIX: Find absolute bounding box minimums to force a 0x0 anchor
                            let finalMinX = 999999;
                            let finalMinY = 999999;
                            for (let i = 0; i < rects.length; i++) {
                                if (rects[i].x < finalMinX) finalMinX = rects[i].x;
                                if (rects[i].y < finalMinY) finalMinY = rects[i].y;
                            }
                            
                            let applyArgs = [window.monitorApplyScript];
                            let summaryString = "";
                            for (let i = 0; i < rects.length; i++) {
                                let r = rects[i];
                                
                                // CORE HYPRLAND FIX: Subtract the minimum so the entire layout grid starts at exactly 0x0.
                                r.x = Math.round(r.x - finalMinX);
                                r.y = Math.round(r.y - finalMinY);
                                
                                let monitorStr = r.name + "," + r.resW + "x" + r.resH + "@" + r.rate + "," + r.x + "x" + r.y + "," + r.sysScale + r.extras;
                                applyArgs.push(monitorStr);
                                summaryString += r.name + " ";
                            }
                            
                            // Gekoppelde machine: welke kant ligt hij nu, ten opzichte van alle schermen samen?
                            if (remoteRect !== null) {
                                let bx1 = 999999, by1 = 999999, bx2 = -999999, by2 = -999999;
                                for (let i = 0; i < rects.length; i++) {
                                    bx1 = Math.min(bx1, rects[i].x + finalMinX); by1 = Math.min(by1, rects[i].y + finalMinY);
                                    bx2 = Math.max(bx2, rects[i].x + finalMinX + rects[i].w); by2 = Math.max(by2, rects[i].y + finalMinY + rects[i].h);
                                }
                                let cx = remoteRect.x + remoteRect.w / 2, cy = remoteRect.y + remoteRect.h / 2;
                                let kant = "links";
                                if (remoteRect.x + remoteRect.w <= bx1 + 30) kant = "links";
                                else if (remoteRect.x >= bx2 - 30) kant = "rechts";
                                else if (remoteRect.y + remoteRect.h <= by1 + 30) kant = "boven";
                                else if (remoteRect.y >= by2 - 30) kant = "onder";
                                else kant = cx < (bx1 + bx2) / 2 ? "links" : "rechts";
                                if (kant !== window.koppelKant) {
                                    window.koppelKant = kant;
                                    Quickshell.execDetached([window.koppelScript, "kant", kant]);
                                }
                            }
                            if (rects.length === 0) return;

                            let postReloadCmd = "pkill -x awww-daemon ; sleep 0.2 ; awww-daemon &";
                            
                            Quickshell.execDetached(applyArgs);
                            Quickshell.execDetached(["sh", "-c", postReloadCmd]);
                            Quickshell.execDetached(["notify-send", "Display Update", "Applied layout for: " + summaryString]);
                        }
                    }
                }
            }
        }
    }
}
