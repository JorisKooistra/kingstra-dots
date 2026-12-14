pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var userOptions: ({})

    function read(path, fallback) {
        const parts = path.split(".");
        let current = userOptions;

        for (const part of parts) {
            if (current === null || current === undefined || typeof current !== "object" || !(part in current)) {
                return fallback;
            }
            current = current[part];
        }

        return current === undefined || current === null ? fallback : current;
    }

    function readInt(path, fallback) {
        const value = read(path, fallback);
        const parsed = Number(value);
        return Number.isInteger(parsed) ? parsed : fallback;
    }

    function readReal(path, fallback) {
        const value = read(path, fallback);
        const parsed = Number(value);
        return Number.isFinite(parsed) ? parsed : fallback;
    }

    function readBool(path, fallback) {
        const value = read(path, fallback);
        return typeof value === "boolean" ? value : fallback;
    }

    function readString(path, fallback) {
        const value = read(path, fallback);
        if (typeof value !== "string")
            return fallback;

        const trimmed = value.trim();
        return trimmed.length > 0 ? trimmed : fallback;
    }

    property QtObject options: QtObject {
        property QtObject appearance: QtObject {
            property string colorSource: root.readString(
                "appearance.colorSource",
                root.readBool("appearance.useMatugenColors", false) ? "matugen" : "kingstra"
            )
            property bool useMatugenColors: colorSource === "matugen"
            property QtObject caelestia: QtObject {
                property bool autoRefresh: root.readBool("appearance.caelestia.autoRefresh", true)
                property int refreshInterval: root.readInt("appearance.caelestia.refreshInterval", 2000)
                property string accentProfile: root.readString("appearance.caelestia.accentProfile", "vibrant")
            }

            property QtObject rounding: QtObject {
                property int unsharpen: root.readInt("appearance.rounding.unsharpen", 2)
                property int verysmall: root.readInt("appearance.rounding.verysmall", 8)
                property int small: root.readInt("appearance.rounding.small", 12)
                property int normal: root.readInt("appearance.rounding.normal", 17)
                property int large: root.readInt("appearance.rounding.large", 23)
                property int full: root.readInt("appearance.rounding.full", 9999)
                property int screenRounding: root.readInt("appearance.rounding.screenRounding", large)
                property int windowRounding: root.readInt("appearance.rounding.windowRounding", 18)
            }

            property QtObject font: QtObject {
                property QtObject family: QtObject {
                    property string main: root.readString("appearance.font.family.main", "sans-serif")
                    property string title: root.readString("appearance.font.family.title", "sans-serif")
                    property string expressive: root.readString("appearance.font.family.expressive", "sans-serif")
                }

                property QtObject pixelSize: QtObject {
                    property int smaller: root.readInt("appearance.font.pixelSize.smaller", 12)
                    property int small: root.readInt("appearance.font.pixelSize.small", 15)
                    property int normal: root.readInt("appearance.font.pixelSize.normal", 16)
                    property int larger: root.readInt("appearance.font.pixelSize.larger", 19)
                    property int huge: root.readInt("appearance.font.pixelSize.huge", 22)
                }
            }

            property QtObject animation: QtObject {
                property QtObject duration: QtObject {
                    property int elementMove: root.readInt("appearance.animation.duration.elementMove", 500)
                    property int elementMoveEnter: root.readInt("appearance.animation.duration.elementMoveEnter", 400)
                    property int elementMoveFast: root.readInt("appearance.animation.duration.elementMoveFast", 200)
                }
            }

            property QtObject sizes: QtObject {
                property real elevationMargin: root.readReal("appearance.sizes.elevationMargin", 10)
            }
        }

        property QtObject overview: QtObject {
            property int rows: root.readInt("overview.rows", 2)
            property int columns: root.readInt("overview.columns", 5)
            property real scale: root.readReal("overview.scale", 0.16)
            property bool enable: root.readBool("overview.enable", true)
            property bool hideEmptyRows: root.readBool("overview.hideEmptyRows", true)
            property bool useWorkspaceMap: root.readBool("overview.useWorkspaceMap", false)
            property var workspaceMap: root.read("overview.workspaceMap", [])
            property bool orderRightLeft: root.readBool("overview.orderRightLeft", false)
            property bool orderBottomUp: root.readBool("overview.orderBottomUp", false)
            property bool previewsEnabled: root.readBool("overview.previewsEnabled", true)
            property string previewMode: root.readString("overview.previewMode", "live")
            property bool includeInactiveMonitorPreviews: root.readBool("overview.includeInactiveMonitorPreviews", true)
            property int previewRecaptureDelayMs: root.readInt("overview.previewRecaptureDelayMs", 60)
            property bool showSpecialWorkspaces: root.readBool("overview.showSpecialWorkspaces", true)
            property var specialWorkspaces: root.read("overview.specialWorkspaces", [])
            property int specialWorkspaceColumns: root.readInt("overview.specialWorkspaceColumns", columns)
            property string emptyWorkspaceWallpaper: root.readString("overview.emptyWorkspaceWallpaper", "")
            property string specialEmptyWorkspaceWallpaper: root.readString("overview.specialEmptyWorkspaceWallpaper", "")
            property real workspaceSpacing: root.readReal("overview.workspaceSpacing", 5)
            property real backgroundPadding: root.readReal("overview.backgroundPadding", 10)
            property real workspaceNumberBaseSize: root.readReal("overview.workspaceNumberBaseSize", 250)
            property QtObject effects: QtObject {
                property bool enableBackdrop: root.readBool("overview.effects.enableBackdrop", false)
                property real backdropOpacity: root.readReal("overview.effects.backdropOpacity", 0.28)
                property real panelOpacity: root.readReal("overview.effects.panelOpacity", 0.92)
                property real workspaceOpacity: root.readReal("overview.effects.workspaceOpacity", 0.86)
                property real emptyWorkspaceWallpaperOverlayOpacity: root.readReal("overview.effects.emptyWorkspaceWallpaperOverlayOpacity", 0.18)
                property real windowOverlayOpacity: root.readReal("overview.effects.windowOverlayOpacity", 0.22)
                property bool enableBlur: root.readBool("overview.effects.enableBlur", false)
                property bool glassMode: root.readBool("overview.effects.glassMode", false)
                property real glassTintStrength: root.readReal("overview.effects.glassTintStrength", 0.35)
                property real glassBorderOpacity: root.readReal("overview.effects.glassBorderOpacity", 0.72)
                property real glassShineOpacity: root.readReal("overview.effects.glassShineOpacity", 0.14)
            }
        }

        property QtObject position: QtObject {
            property int topMargin: root.readInt("position.topMargin", 100)
        }

        property QtObject windowPreview: QtObject {
            property real iconToWindowRatio: root.readReal("windowPreview.iconToWindowRatio", 0.25)
            property real iconToWindowRatioCompact: root.readReal("windowPreview.iconToWindowRatioCompact", 0.45)
            property real xwaylandIndicatorToIconRatio: root.readReal("windowPreview.xwaylandIndicatorToIconRatio", 0.35)
            property real inactiveMonitorOpacity: root.readReal("windowPreview.inactiveMonitorOpacity", 0.4)
        }

        property QtObject hacks: QtObject {
            property int arbitraryRaceConditionDelay: root.readInt("hacks.arbitraryRaceConditionDelay", 150)
            property int hyprlandEventDebounceMs: root.readInt("hacks.hyprlandEventDebounceMs", 40)
        }
    }

    Process {
        id: loadUserConfig
        command: [
            "sh",
            "-lc",
            "cfg=\"${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/overview/config.json\"; mods=\"${XDG_STATE_HOME:-$HOME/.local/state}/kingstra/modules.json\"; [ -r \"$cfg\" ] && cat \"$cfg\"; printf '\\n@@modules@@\\n'; [ -r \"$mods\" ] && cat \"$mods\"; true"
        ]
        stdout: StdioCollector {
            id: configCollector
            onStreamFinished: {
                const parts = configCollector.text.split("@@modules@@");
                const payload = parts[0].trim();
                if (!payload)
                    return;

                try {
                    const parsed = JSON.parse(payload);
                    if (typeof parsed === "object" && parsed !== null) {
                        root.applyModuleChoices(parsed, (parts[1] || "").trim());
                        root.userOptions = parsed;
                    } else {
                        console.warn("overview: config.json must contain a JSON object; ignoring file");
                    }
                } catch (error) {
                    console.warn("overview: failed to parse user config.json; using defaults", error);
                }
            }
        }
    }

    // Keuzes uit Instellingen › Modules › Overzicht (modules.json,
    // "overzicht") gaan over config.json heen. Woorden, geen getallen.
    function applyModuleChoices(parsed, modulesText) {
        let choice = {};
        try {
            const mods = JSON.parse(modulesText || "{}");
            if (mods && typeof mods.overzicht === "object" && mods.overzicht !== null)
                choice = mods.overzicht;
        } catch (error) {
            return;
        }
        const ov = parsed.overview = Object.assign({}, parsed.overview || {});
        const fx = ov.effects = Object.assign({}, ov.effects || {});
        const scales = { klein: 0.15, normaal: 0.19, groot: 0.24 };
        if (scales[choice.grootte] !== undefined) ov.scale = scales[choice.grootte];
        if (["1", "2", "3"].indexOf(String(choice.rijen)) >= 0) ov.rows = Number(choice.rijen);
        if (choice.voorbeelden === "live") { ov.previewsEnabled = true; ov.previewMode = "live"; }
        else if (choice.voorbeelden === "rustig") { ov.previewsEnabled = true; ov.previewMode = "event"; }
        else if (choice.voorbeelden === "uit") ov.previewsEnabled = false;
        if (typeof choice.dimmen === "boolean") fx.enableBackdrop = choice.dimmen;
        if (typeof choice.legeRijen === "boolean") ov.hideEmptyRows = !choice.legeRijen;
        if (typeof choice.speciaal === "boolean") ov.showSpecialWorkspaces = choice.speciaal;
    }

    // Opnieuw inlezen, zodat een keuze in Instellingen geldt bij de
    // volgende keer openen zonder het overzicht te herstarten.
    function reload() {
        if (!loadUserConfig.running)
            loadUserConfig.running = true;
    }

    Component.onCompleted: {
        loadUserConfig.running = true;
    }
}
