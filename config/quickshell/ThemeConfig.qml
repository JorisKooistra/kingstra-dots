pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property string theme: "organic"
    property string name: "Organic"
    property string icon: "󰌪"

    property int borderRadius: 12
    property int borderWidth: 2
    property int gapsIn: 5
    property int gapsOut: 10
    property real barOpacity: 0.85
    property real popupOpacity: 0.92
    property int blurSize: 8
    property int blurPasses: 3
    property real animationSpeed: 1.0

    property string uiFont: "Inter"
    property int uiFontSize: 13
    property string monoFont: "JetBrainsMono Nerd Font"
    property int monoFontSize: 12
    property string displayFont: "Inter"
    property string fontWeightName: "regular"
    property real letterSpacing: 0.0
    property string iconTheme: "Papirus-Dark"

    property int barHeight: 40
    property string barPosition: "top"
    // Rail volgens het thema, tenzij Rail-indeling hem in dit thema aan- of
    // uitzet (rail-layout.json, "rail": "on"/"off").
    property bool themeRailEnabled: false
    property var railOverrides: ({})
    readonly property string railOverride: String(railOverrides[theme] || "")
    readonly property bool barRailEnabled: railOverride === "on" ? true
        : (railOverride === "off" ? false : themeRailEnabled)
    property string barRailEdge: "left"
    property int barRailWidth: 52
    // Statusstrook volgens de stijl, tenzij Instellingen › Modules ›
    // Statusstrook hem uitzet of een andere rand of hoogte kiest.
    property bool themeStripEnabled: true
    property string themeStripEdge: "top"
    property int themeStripHeight: 40
    readonly property string stripEdgeChoice: String(ShellModules.opt("statusstrook", "rand", "stijl"))
    readonly property string stripHeightChoice: String(ShellModules.opt("statusstrook", "hoogte", "stijl"))
    readonly property bool barStatusStripEnabled: themeStripEnabled && ShellModules.on("statusstrook")
    readonly property string barStatusStripEdge: stripEdgeChoice === "boven" ? "top"
        : stripEdgeChoice === "onder" ? "bottom" : themeStripEdge
    readonly property int barStatusStripHeight: stripHeightChoice === "laag" ? 32
        : stripHeightChoice === "normaal" ? 38
        : stripHeightChoice === "hoog" ? 46 : themeStripHeight
    property bool barZoneSchemaLoaded: false
    // Pas true als theme.json gelezen (of ontbrekend) is. Zo flitst de oude
    // BarShell niet met zijn eigen ruimtereservering op tijdens het opstarten,
    // waardoor alle vensters omhoog en weer omlaag sprongen.
    property bool themeFileParsed: false
    property string barTemplate: "auto"
    property int topBarLooseBlocksOverride: -1
    property string barShape: "rounded"
    property string barWidthMode: "full"
    property bool barFloating: false
    property bool barAttachToScreenEdge: true
    property string barTopEdgeStyle: "soft"
    property string barBottomEdgeStyle: "soft"
    property string clockStyle: "digital"
    property string widgetShape: "rounded"
    property string widgetSurfaceStyle: "standard"
    property string particleType: "none"
    property int particleCount: 0
    property real particleSpeed: 0.0
    property string ambientEffect: "theme-default"
    property real effectIntensity: 1.0
    property int effectCycleMs: 0
    property real hoverReactivity: 0.4
    property bool continuousEffects: false
    property string textureOverlayAsset: ""
    property string terminalOverlayAsset: ""
    property real terminalOverlayOpacity: 0.0

    property string materialTexture: "none"
    property real materialOverlayOpacity: 0.0
    property real materialGlowIntensity: 0.0

    property string styleFamily: "organic"
    // Uitvoering van de spelers (draaitafel, walkman, discman, koptelefoon):
    // volgt het gekozen thema, en alleen bij een onbekend thema de stijl-
    // familie. Eén plek, zodat kleine en grote speler altijd hetzelfde zijn.
    readonly property string deviceLook: theme === "organic" ? "wood"
        : theme === "neon" ? "neon" : theme === "paper" ? "paper"
        : theme === "mono" || theme === "mono-accent" || theme === "matte" ? "mono"
        : styleFamily === "organic" ? "wood" : styleFamily === "neon" ? "neon" : styleFamily === "paper" ? "paper" : "mono"
    property string styleDensity: "comfortable"
    property string styleSurfaceMode: "soft-glass"
    property string styleMotion: "gentle"
    property real stylePanelShadow: 0.22
    property real styleOutlineStrength: 0.18
    property real styleGlassStrength: 0.10
    property int styleWidgetRadius: 16
    property int stylePanelPadding: 14

    property string drawerStyle: "context-card"
    property string moduleDensity: "balanced"
    property string workspacePreview: "hybrid"
    property string railAccent: "none"

    property string terminalCursorStyle: "block"
    property real terminalBgOpacity: 0.90
    property bool terminalBlur: false
    property int terminalPadding: 10

    property string rawJson: ""

    readonly property int fontWeight: mapFontWeight(fontWeightName)
    readonly property int headingWeight: theme === "matte" ? Font.Medium : Font.Black
    readonly property int emphasisWeight: theme === "matte" ? Font.Medium : Font.Bold

    // ---- Ontwerptokens voor panelen en popups ------------------------------
    // Afgeleid van het actieve thema; panelen gebruiken deze in plaats van
    // vaste waarden, zodat een thema overal doorwerkt. Beweging loopt via
    // duration()/durationToken()/easingToken() hieronder.

    // Matte gebruikt het rustige UI-lettertype; andere thema's behouden hun
    // mono-lettertype voor paneeltekst.
    readonly property var installedFontFamilies: Qt.fontFamilies()
    readonly property string textFont: theme === "matte" && fontInstalled(uiFont) ? uiFont : fontInstalled(monoFont) ? monoFont : "JetBrains Mono"
    // Nerd Font-iconen: vast, want alleen deze familie heeft alle glyphs.
    readonly property string iconFont: "Iosevka Nerd Font"

    function fontInstalled(name) {
        if (!name) return false;
        let list = installedFontFamilies || [];
        for (let i = 0; i < list.length; i++) {
            if (list[i] === name) return true;
        }
        return false;
    }

    readonly property string effectiveBarTemplate: deriveBarTemplate(barPosition, barTemplate)
    readonly property real motionDurationScale: {
        let speed = clamp(Number(animationSpeed) || 1.0, 0.25, 3.0);
        let motion = String(styleMotion || "gentle").toLowerCase();
        let motionModifier = 1.0;
        if (motion === "firm") motionModifier = 0.78;
        if (motion === "gentle") motionModifier = 1.08;
        if (motion === "minimal") motionModifier = 0.60;
        // De profielen die de thema's en Instellingen echt gebruiken.
        if (motion === "snappy") motionModifier = 0.88;
        if (motion === "calm") motionModifier = 1.15;
        return motionModifier / speed;
    }

    function clamp(value, minimum, maximum) {
        return Math.max(minimum, Math.min(maximum, value));
    }

    function intOr(value, fallback) {
        let parsed = parseInt(value);
        return isNaN(parsed) ? fallback : parsed;
    }

    function duration(value) {
        if (typeof value === "string") return durationToken(value);
        let parsed = Number(value);
        if (isNaN(parsed) || parsed <= 0) return 0;
        return Math.max(1, Math.round(parsed * motionDurationScale));
    }

    // Kort gehouden: panelen groeien uit een schermrand en zijn dagelijks
    // gereedschap, dus de beweging moet af zijn tegen de tijd dat je oog er is.
    function durationToken(name) {
        let token = String(name || "medium").toLowerCase();
        let ms = token === "fast" ? 120
               : token === "slow" ? 300
               : token === "spatial" ? 260
               // Veer: iets langer, zodat het uitlopen te zien is.
               : token === "spring" ? (springMotion ? 420 : 260)
               : 180;
        return duration(ms);
    }

    function easingToken(name) {
        let token = String(name || "standard").toLowerCase();
        // OutBack schiet door en laat een paneel terugveren; op de korte
        // spatial-duur leest dat als trillen in plaats van als accent.
        if (token === "emphasized") return Easing.OutQuint;
        if (token === "effects") return Easing.InOutSine;
        // Veer-animaties (panelen, eiland): licht doorschieten en terugveren.
        // Uit (motion.json "springs": false) = de oude rustige curve.
        if (token === "spring") return springMotion ? Easing.OutBack : Easing.OutQuint;
        return Easing.OutCubic;
    }

    function mapFontWeight(value) {
        let normalized = String(value || "regular").toLowerCase();
        if (normalized === "thin") return Font.Thin;
        if (normalized === "extralight" || normalized === "ultralight") return Font.ExtraLight;
        if (normalized === "light") return Font.Light;
        if (normalized === "medium") return Font.Medium;
        if (normalized === "demibold" || normalized === "semibold") return Font.DemiBold;
        if (normalized === "bold") return Font.Bold;
        if (normalized === "extrabold" || normalized === "ultrabold") return Font.ExtraBold;
        if (normalized === "black" || normalized === "heavy") return Font.Black;
        return Font.Normal;
    }

    function normalizeBarPosition(value) {
        let normalized = String(value || "top").toLowerCase();
        if (normalized === "bottom" || normalized === "left" || normalized === "right") {
            return normalized;
        }
        return "top";
    }

    function canonicalTheme(value) {
        let normalized = String(value || "organic").toLowerCase();
        if (normalized === "paper" || normalized === "organic" || normalized === "neon" || normalized === "mono" || normalized === "mono-accent" || normalized === "matte") return normalized;
        // Oude themanamen uit bestaande state omzetten naar de huidige thema's.
        if (normalized === "botanical" || normalized === "animated") return "organic";
        if (normalized === "modern" || normalized === "cyber" || normalized === "space" || normalized === "ocean") return "neon";
        if (normalized === "rocky") return "mono";
        return "organic";
    }

    function normalizeBarTemplate(value) {
        let normalized = String(value || "auto").toLowerCase();
        if (normalized === "horizontal" || normalized === "sidebar" || normalized === "compact-sidebar") {
            return normalized;
        }
        return "auto";
    }

    function normalizeEdge(value, fallback) {
        let normalized = String(value || fallback).toLowerCase();
        return normalized === "top" || normalized === "bottom" || normalized === "left" || normalized === "right"
            ? normalized : fallback;
    }

    function deriveBarTemplate(position, template) {
        let normalizedPosition = normalizeBarPosition(position);
        let normalizedTemplate = normalizeBarTemplate(template);
        if (normalizedPosition === "left" || normalizedPosition === "right") {
            return normalizedTemplate === "compact-sidebar" ? "compact-sidebar" : "sidebar";
        }
        return "horizontal";
    }

    // Leest theme.json. Wordt bij het aanmaken meteen (blokkerend) aangeroepen,
    // zodat strip, rail en reserveringen direct hun echte maat hebben: geen
    // tussenstand met standaardwaarden waarbij vensters in stappen schuiven,
    // ook niet bij herladen.
    function rereadThemeFile() {
        themeFileView.reload();
        applyThemeText(themeFileView.text());
    }

    function applyThemeText(raw) {
        let txt = String(raw || "").trim();
        if (txt === "") { root.themeFileParsed = true; return; }
        if (txt === root.rawJson) { root.themeFileParsed = true; return; }

        root.rawJson = txt;
        try {
            let data = JSON.parse(txt);
            let material = data.material || {};
            let terminal = data.terminal || {};

            if (data.theme !== undefined) root.theme = root.canonicalTheme(data.theme);
            if (data.name !== undefined) root.name = String(data.name);
            if (data.icon !== undefined) root.icon = String(data.icon);

            if (data.border_radius !== undefined) root.borderRadius = root.intOr(data.border_radius, root.borderRadius);
            if (data.border_width !== undefined) root.borderWidth = root.intOr(data.border_width, root.borderWidth);
            if (data.gaps_in !== undefined) root.gapsIn = root.intOr(data.gaps_in, root.gapsIn);
            if (data.gaps_out !== undefined) root.gapsOut = root.intOr(data.gaps_out, root.gapsOut);
            if (data.bar_opacity !== undefined) root.barOpacity = root.clamp(Number(data.bar_opacity), 0.15, 1.0);
            if (data.popup_opacity !== undefined) root.popupOpacity = root.clamp(Number(data.popup_opacity), 0.15, 1.0);
            if (data.blur_size !== undefined) root.blurSize = root.intOr(data.blur_size, root.blurSize);
            if (data.blur_passes !== undefined) root.blurPasses = root.intOr(data.blur_passes, root.blurPasses);
            if (data.animation_speed !== undefined) root.animationSpeed = root.clamp(Number(data.animation_speed), 0.25, 3.0);

            if (data.ui_font !== undefined) root.uiFont = String(data.ui_font);
            if (data.ui_font_size !== undefined) root.uiFontSize = root.intOr(data.ui_font_size, root.uiFontSize);
            if (data.mono_font !== undefined) root.monoFont = String(data.mono_font);
            if (data.mono_font_size !== undefined) root.monoFontSize = root.intOr(data.mono_font_size, root.monoFontSize);
            if (data.display_font !== undefined) root.displayFont = String(data.display_font);
            if (data.font_weight !== undefined) root.fontWeightName = String(data.font_weight);
            if (data.letter_spacing !== undefined) root.letterSpacing = Number(data.letter_spacing) || 0.0;
            if (data.icon_theme !== undefined) root.iconTheme = String(data.icon_theme);

            if (data.bar_height !== undefined) {
                let parsedBarHeight = Number(data.bar_height);
                if (!isNaN(parsedBarHeight)) {
                    root.barHeight = parseInt(root.clamp(parsedBarHeight, 36, 96));
                }
            }
            if (data.bar_position !== undefined) root.barPosition = root.normalizeBarPosition(data.bar_position);
            let legacyPosition = root.normalizeBarPosition(data.bar_position !== undefined ? data.bar_position : root.barPosition);
            root.barZoneSchemaLoaded = data.bar_rail_enabled !== undefined
                || data.bar_status_strip_enabled !== undefined;
            root.themeRailEnabled = data.bar_rail_enabled !== undefined
                ? !!data.bar_rail_enabled : (legacyPosition === "left" || legacyPosition === "right");
            root.barRailEdge = root.normalizeEdge(data.bar_rail_edge, legacyPosition === "right" ? "right" : "left");
            root.barRailWidth = parseInt(root.clamp(Number(data.bar_rail_width !== undefined ? data.bar_rail_width : 52), 44, 96));
            root.themeStripEnabled = data.bar_status_strip_enabled !== undefined
                ? !!data.bar_status_strip_enabled : (legacyPosition === "top" || legacyPosition === "bottom");
            root.themeStripEdge = root.normalizeEdge(data.bar_status_strip_edge, legacyPosition === "bottom" ? "bottom" : "top");
            root.themeStripHeight = parseInt(root.clamp(Number(data.bar_status_strip_height !== undefined ? data.bar_status_strip_height : root.barHeight), 30, 96));
            if (data.bar_template !== undefined) root.barTemplate = root.normalizeBarTemplate(data.bar_template);
            if (data.topbar_loose_blocks !== undefined) {
                root.topBarLooseBlocksOverride = data.topbar_loose_blocks ? 1 : 0;
            } else {
                root.topBarLooseBlocksOverride = -1;
            }
            if (data.bar_shape !== undefined) root.barShape = String(data.bar_shape);
            if (data.bar_width_mode !== undefined) root.barWidthMode = String(data.bar_width_mode);
            if (data.bar_floating !== undefined) root.barFloating = !!data.bar_floating;
            if (data.bar_attach_to_screen_edge !== undefined) root.barAttachToScreenEdge = !!data.bar_attach_to_screen_edge;
            if (data.bar_top_edge_style !== undefined) root.barTopEdgeStyle = String(data.bar_top_edge_style);
            if (data.bar_bottom_edge_style !== undefined) root.barBottomEdgeStyle = String(data.bar_bottom_edge_style);
            if (data.clock_style !== undefined) root.clockStyle = String(data.clock_style);
            if (data.widget_shape !== undefined) root.widgetShape = String(data.widget_shape);
            if (data.widget_surface !== undefined) root.widgetSurfaceStyle = String(data.widget_surface);
            if (data.particle_type !== undefined) root.particleType = String(data.particle_type);
            if (data.particle_count !== undefined) root.particleCount = parseInt(root.clamp(Number(data.particle_count), 0, 50));
            if (data.particle_speed !== undefined) root.particleSpeed = root.clamp(Number(data.particle_speed), 0.0, 2.0);
            if (data.ambient_effect !== undefined) root.ambientEffect = String(data.ambient_effect);
            if (data.effect_intensity !== undefined) root.effectIntensity = root.clamp(Number(data.effect_intensity), 0.0, 2.0);
            if (data.effect_cycle_ms !== undefined) root.effectCycleMs = parseInt(root.clamp(Number(data.effect_cycle_ms), 0, 30000));
            if (data.hover_reactivity !== undefined) root.hoverReactivity = root.clamp(Number(data.hover_reactivity), 0.0, 1.0);
            if (data.continuous_effects !== undefined) root.continuousEffects = !!data.continuous_effects;
            if (data.texture_overlay_asset !== undefined) root.textureOverlayAsset = String(data.texture_overlay_asset);
            if (data.terminal_overlay_asset !== undefined) root.terminalOverlayAsset = String(data.terminal_overlay_asset);
            if (data.terminal_overlay_opacity !== undefined) root.terminalOverlayOpacity = root.clamp(Number(data.terminal_overlay_opacity), 0.0, 1.0);

            if (material.texture !== undefined) root.materialTexture = String(material.texture);
            if (material.texture_asset !== undefined) root.textureOverlayAsset = String(material.texture_asset);
            if (material.overlay_opacity !== undefined) root.materialOverlayOpacity = root.clamp(Number(material.overlay_opacity), 0.0, 0.35);
            if (material.glow_intensity !== undefined) root.materialGlowIntensity = root.clamp(Number(material.glow_intensity), 0.0, 0.35);

            let style = data.style_profile || {};
            if (style.family !== undefined) root.styleFamily = String(style.family);
            if (style.density !== undefined) root.styleDensity = String(style.density);
            if (style.surface_mode !== undefined) root.styleSurfaceMode = String(style.surface_mode);
            if (style.motion !== undefined) root.styleMotion = String(style.motion);
            if (style.panel_shadow !== undefined) root.stylePanelShadow = root.clamp(Number(style.panel_shadow), 0.0, 0.5);
            if (style.outline_strength !== undefined) root.styleOutlineStrength = root.clamp(Number(style.outline_strength), 0.0, 0.5);
            if (style.glass_strength !== undefined) root.styleGlassStrength = root.clamp(Number(style.glass_strength), 0.0, 0.5);
            if (style.widget_radius !== undefined) root.styleWidgetRadius = root.intOr(style.widget_radius, root.styleWidgetRadius);
            if (style.panel_padding !== undefined) root.stylePanelPadding = root.intOr(style.panel_padding, root.stylePanelPadding);

            let barDynamics = data.bar_dynamics || {};
            if (barDynamics.drawer_style !== undefined) root.drawerStyle = String(barDynamics.drawer_style);
            if (barDynamics.module_density !== undefined) root.moduleDensity = String(barDynamics.module_density);
            if (barDynamics.workspace_preview !== undefined) root.workspacePreview = String(barDynamics.workspace_preview);
            if (barDynamics.rail_accent !== undefined) root.railAccent = String(barDynamics.rail_accent);

            if (terminal.cursor_style !== undefined) root.terminalCursorStyle = String(terminal.cursor_style);
            if (terminal.bg_opacity !== undefined) root.terminalBgOpacity = root.clamp(Number(terminal.bg_opacity), 0.15, 1.0);
            if (terminal.blur !== undefined) root.terminalBlur = !!terminal.blur;
            if (terminal.padding !== undefined) root.terminalPadding = root.intOr(terminal.padding, root.terminalPadding);
        } catch (e) {}
        root.themeFileParsed = true;
    }

    FileView {
        id: themeFileView
        path: Quickshell.env("HOME") + "/.config/quickshell/theme.json"
        watchChanges: true
        preload: true
        onLoadFailed: root.themeFileParsed = true
        blockLoading: true
        onInternalTextChanged: root.applyThemeText(__text)
    }

    // QS 0.3.0: watchChanges mist inode-vervanging; poll als vangnet
    Timer { interval: 5000; running: true; repeat: true; onTriggered: themeFileView.reload() }

    // Alleen de rail-keuze per thema; de rest van de indeling leest RailLayout.
    function applyRailOverrides(raw) {
        try {
            let themes = (JSON.parse(String(raw || "").trim() || "{}").themes) || {};
            let next = {};
            for (let key in themes) {
                let choice = themes[key] ? themes[key].rail : "";
                if (choice === "on" || choice === "off") next[key] = choice;
            }
            if (JSON.stringify(next) !== JSON.stringify(root.railOverrides)) root.railOverrides = next;
        } catch (e) {}
    }
    // Veer-animaties in panelen en het eiland. Standaard aan; Instellingen ›
    // Uiterlijk of `kingstra veren aan|uit` schrijft motion.json.
    property bool springMotion: true
    // Hyprland-thema-effecten (blursoort, wiebelende vensters); `kingstra effecten`.
    property bool themeEffects: true
    // Hoe ver een veer doorschiet (OutBack-overshoot; 1.7 ≈ 10% voorbij het doel).
    readonly property real springOvershoot: 1.7
    FileView {
        id: motionView
        path: Quickshell.env("HOME") + "/.local/state/kingstra/motion.json"
        watchChanges: true
        preload: true
        printErrors: false
        onLoaded: {
            try {
                let data = JSON.parse(text() || "{}");
                root.springMotion = data.springs !== false;
                root.themeEffects = data.effects !== false;
            } catch (e) {}
        }
        onLoadFailed: { root.springMotion = true; root.themeEffects = true; }
        onFileChanged: reload()
    }

    FileView {
        id: railLayoutView
        path: Quickshell.env("HOME") + "/.local/state/kingstra/rail-layout.json"
        watchChanges: true
        preload: true
        blockLoading: true
        onLoaded: root.applyRailOverrides(text())
        onFileChanged: reload()
    }

    Component.onCompleted: {
        root.applyThemeText(themeFileView.text());
        root.applyRailOverrides(railLayoutView.text());
    }
    Timer { interval: 2000; running: true; repeat: true; onTriggered: railLayoutView.reload() }
}
