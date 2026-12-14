import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../"
import "PickerLogic.js" as Logic

PanelWindow {
    id: root
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    screen: Quickshell.screens.find(s => s.name === Quickshell.env("KINGSTRA_PICKER_MONITOR")) || Quickshell.screens[0]
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "kingstra-wallpaper-picker"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    MatugenColors {
        id: c
    }
    // Append rows to a real model. Changing an integer GridView model resets
    // its content position whenever Wallhaven adds another page.
    ListModel {
        id: tileModel
    }
    readonly property string uiFont: ThemeConfig.uiFont
    readonly property real wheelFactor: Math.max(0.01, Number(Quickshell.env("KINGSTRA_PICKER_SCROLL_FACTOR")) || 1)
    readonly property real uiRadius: Math.max(0, Math.min(12, ThemeConfig.styleWidgetRadius))
    readonly property string helper: decodeURIComponent(Qt.resolvedUrl("backend.py").toString().replace(/^file:\/\//, ""))
    readonly property url cardShader: "file://" + Quickshell.env("KINGSTRA_PICKER_SHADER")
    readonly property url cardVertexShader: "file://" + Quickshell.env("KINGSTRA_PICKER_VERTEX_SHADER")
    property string mode: "hex"
    property string sortMode: "color"
    property var pickerLayout: ({})
    property string sourceTab: "local"
    readonly property bool online: sourceTab !== "local"
    property var extraSources: []
    // Welke tabs je ziet stel je in bij Instellingen › Bureaublad › Wallpapers.
    property var hiddenSources: ["goodfon", "hdqwalls", "pixabay", "wallpaperscraft", "wallpaperswide", "wallpaperscom"]
    readonly property var allSources: [{id: "local", label: "Collectie"}, {id: "wallhaven", label: "Wallhaven", url: "https://wallhaven.cc/"}, {id: "nasa", label: "NASA", url: "https://images.nasa.gov/"}, {id: "commons", label: "Commons", url: "https://commons.wikimedia.org/"}].concat(extraSources.filter(source => source.id !== "wallhaven")).filter(source => source.id === "local" || source.id === sourceTab || hiddenSources.indexOf(source.id) < 0)
    readonly property var sourceInfo: allSources.find(source => source.id === sourceTab) || ({})
    readonly property bool externalSource: sourceInfo.externalOnly === true
    readonly property bool videoSource: sourceInfo.media === "video"
    readonly property bool pixabayLike: sourceTab === "pixabay" || sourceTab === "pixabayvideo"
    // Collectie: alles, alleen foto's of alleen video's.
    property string mediaFilter: "all"
    readonly property string sourceName: (allSources.find(source => source.id === sourceTab) || {}).label || "Wallpapers"
    readonly property bool hasRemoteColors: ["wallhaven", "pixabay"].includes(sourceTab)
    readonly property string safetyNote: online && !externalSource && !["wallhaven", "pixabay", "pixabayvideo"].includes(sourceTab) ? "Geen instelbaar SFW-filter bij deze bron" : ""
    readonly property var pixabayCategories: [""].concat((extraSources.find(source => source.id === "pixabay") || {}).categories || [])
    property var wallhavenPurity: [true, false, false]
    readonly property string purityMask: wallhavenPurity.map(checked => checked ? "1" : "0").join("")
    property bool safeSearch: true
    property bool excludeAi: false
    readonly property string aiNote: excludeAi && online ? (sourceTab === "wallhaven" ? "AI-art-tag uitgesloten" : (sourceTab === "backiee" ? "AI-filter op bronmarkeringen" : "AI-filter op beschikbare labels; ontbrekende labels blijven mogelijk")) : ""
    property bool credentialsOpen: false
    property string credentialsMessage: ""
    property var pendingCredential: ({})
    readonly property bool credentialBusy: credentialProcess.running
    property string sourceNotice: ""
    property bool backdropEnabled: true
    readonly property var selectedPalette: thumbnailFor(chosen).palette || chosen.palette || []
    readonly property var selectedTags: Array.from(new Set((chosen.tags || []).concat(sourceTab === "local" ? (chosen.folder || "").split("/") : []).filter(Boolean)))
    property string operationLabel: "Even geduld…"
    property string operationStage: ""
    property int operationPercent: -1
    property string waitingDownloadId: ""
    readonly property string operationButtonLabel: operationStage === "download" || operationStage === "metadata" ? (operationPercent < 0 ? "Downloaden…" : operationPercent + "%") : operationStage === "colors" ? "Kleuren…" : operationStage === "apps" ? "Afronden…" : operationStage === "convert" ? (operationPercent < 0 ? "Omzetten…" : "Omzetten " + operationPercent + "%") : "Instellen…"
    property string currentPath: ""
    property bool tagsUpdated: false
    property string folder: ""
    property var localItems: []
    property bool catalogInitialized: false
    property var remoteItems: []
    property var thumbnails: ({})
    property var items: []
    property int selected: 0
    property bool favoritesOnly: false
    property string message: ""
    property int remotePage: 1
    property int remoteLastPage: 1
    property bool pendingApply: false
    property bool quitAfterApply: false
    property bool paletteOpen: false
    property var paletteGroups: []
    property var preferenceQueue: []
    property string colorFilter: ""
    property int localHue: -1
    property int pendingSearchPage: 0
    property bool pendingSearchForce: false
    property string lastSearchSignature: ""
    property string remoteSeed: ""
    property int activeSearchPage: 0
    property bool remoteLoadFailed: false
    property bool previewOpen: false
    property var previewInfo: ({})
    property string previewSource: ""
    property string previewMessage: ""
    property string pendingPreviewId: ""
    property string activePreviewId: ""
    readonly property bool previewLoading: previewProcess.running
    property double startedMs: Date.now()
    readonly property var chosen: selected >= 0 && selected < items.length ? items[selected] : ({})
    readonly property bool busy: !!waitingDownloadId || downloadProcess.running || applyProcess.running || removeProcess.running
    readonly property bool loading: online ? searchProcess.running : (catalogProcess.running || catalogDelay.running)
    readonly property var wallhavenColors: ["cc0000", "ff6600", "ffcc33", "77cc33", "669900", "66cccc", "0099cc", "0066cc", "333399", "663399", "993399", "ea4c88", "999999"]
    readonly property var localColors: ["dd3333", "dd9933", "c1d635", "76ce36", "33bb55", "33b88c", "33aabd", "3377cc", "6655cc", "aa55cc", "cc55bb", "cc557d", "999999"]
    readonly property var colorNames: ["Rood", "Oranje", "Geel", "Lichtgroen", "Groen", "Turkoois", "Lichtblauw", "Blauw", "Donkerblauw", "Paars", "Purper", "Roze", "Grijs"]

    function worker(args) {
        return ["python3", helper].concat(args);
    }
    function parse(text) {
        try {
            return JSON.parse(text);
        } catch (e) {
            return {};
        }
    }
    function identity(item) {
        return item.id || item.path || "";
    }
    function showMessage(text) {
        message = text;
        if (previewOpen)
            previewMessage = text;
    }
    function handleAiExclusion(event) {
        if (!event.aiExcluded) return;
        remoteItems = remoteItems.filter(item => item.id !== event.id);
        if (activePreviewId === event.id) previewOpen = false;
        filter(true);
        showMessage(event.message);
    }
    function close() {
        quitAfterApply = true;
        root.visible = false;
        finishClose();
    }
    function finishClose() {
        if (quitAfterApply && !busy && !credentialBusy && !preferencesProcess.running && !preferenceQueue.length)
            Qt.quit();
    }
    function filter(appendOnly) {
        let previous = identity(chosen);
        let query = sourceTab === "local" ? searchField.text.toLowerCase().trim() : "";
        let next = (sourceTab === "local" ? localItems : remoteItems).filter(item => (!excludeAi || !Logic.isAi(item)) && (!favoritesOnly || item.favorite) && (sourceTab !== "local" || mediaFilter === "all" || (item.type || "static") === mediaFilter) && (sourceTab !== "local" || localHue < 0 || (thumbnailFor(item).hue === undefined ? item.hue : thumbnailFor(item).hue) === localHue) && (!query || (item.name + " " + (item.displayName || "") + " " + (item.folder || "") + " " + (item.tags || []).join(" ") + " " + (item.tagAliases || []).join(" ")).toLowerCase().includes(query)));
        if (sourceTab === "local") {
            if (sortMode === "name")
                next.sort((a, b) => a.name.localeCompare(b.name));
            else if (sortMode === "date")
                next.sort((a, b) => b.mtime - a.mtime);
            else
                next.sort((a, b) => Logic.compareColors(Object.assign({}, a, thumbnailFor(a)), Object.assign({}, b, thumbnailFor(b))));
        }
        let structureChanged = next.length !== items.length || next.some((item, i) => identity(item) !== identity(items[i]));
        let samePrefix = tileModel.count <= next.length;
        for (let i = 0; samePrefix && i < tileModel.count; i++)
            samePrefix = tileModel.get(i).entryKey === identity(next[i]);
        items = next;
        if (!samePrefix)
            tileModel.clear();
        for (let i = tileModel.count; i < next.length; i++)
            tileModel.append({
                entryKey: identity(next[i])
            });
        let index = next.findIndex(item => identity(item) === (previous || currentPath));
        selected = Math.max(0, index);
        if (structureChanged && !appendOnly)
            Qt.callLater(function () {
                position(false);
            });
    }
    function position(animate) {
        if (views.item && views.item.positionSelected)
            views.item.positionSelected(animate !== false);
    }
    function navigate(delta) {
        if (!items.length)
            return;
        selected = online ? Math.max(0, Math.min(items.length - 1, selected + delta)) : Logic.modulo(selected + delta, items.length);
        position(true);
    }
    function navigateVertical(delta) {
        if (mode === "wall")
            navigate(delta * (views.item ? views.item.columns : 1));
        else if (mode !== "hex" || (delta < 0 ? selected % viewport.hexRows > 0 : selected % viewport.hexRows < viewport.hexRows - 1))
            navigate(delta);
    }
    function navigateColumns(delta) {
        if (!items.length)
            return;
        if (views.item && views.item.navigateColumns) {
            views.item.navigateColumns(delta);
            return;
        }
        let rows = mode === "hex" ? Math.max(1, Math.min(5, pickerLayout.hexRows || 2)) : (mode === "mosaic" ? 2 : 1);
        let column = Logic.modulo(Math.floor(selected / rows) + delta, Math.ceil(items.length / rows));
        let row = Math.min(selected % rows, items.length - column * rows - 1);
        selected = column * rows + row;
        position(true);
    }
    function select(index) {
        selected = index;
        viewport.forceActiveFocus();
    }
    function focusBrowser() {
        viewport.forceActiveFocus();
    }
    function activate(index) {
        if (index < 0 || index >= items.length)
            return;
        // Tijdens downloaden/omzetten blijft rondkijken mogen; alleen een
        // tweede instellen/opslaan wacht tot de eerste klaar is.
        if (busy && !online) {
            selected = index;
            showMessage("Even geduld: " + operationLabel.replace(/…$/, "") + " loopt nog");
            return;
        }
        selected = index;
        if (views.item && views.item.pause)
            views.item.pause();
        if (online)
            openPreview(index);
        else
            applyPath(items[index].path);
    }
    function openPreview(index) {
        if (index < 0 || index >= items.length)
            return;
        selected = index;
        previewInfo = ({});
        previewMessage = "";
        if (!online) {
            // Eigen bestand: geen download nodig, meteen tonen/afspelen.
            let item = items[index];
            previewInfo = {
                dimensions: thumbnailFor(item).dimensions || item.dimensions || "",
                tags: item.tags || []
            };
            previewSource = "file://" + item.path.split("/").map(encodeURIComponent).join("/");
            previewOpen = true;
            if (views.item && views.item.pause)
                views.item.pause();
            return;
        }
        // Decode only the full image. A thumbnail followed by the original
        // creates a distracting second resize/flash in this large preview.
        previewSource = "";
        previewOpen = true;
        if (views.item && views.item.pause)
            views.item.pause();
        pendingPreviewId = chosen.id;
        if (previewProcess.running) {
            if (activePreviewId === pendingPreviewId)
                pendingPreviewId = "";
            else if (!waitingDownloadId)
                previewProcess.running = false;
            return;
        }
        drainPreview();
    }
    function drainPreview() {
        if (previewProcess.running || !pendingPreviewId)
            return;
        activePreviewId = pendingPreviewId;
        previewProcess.command = worker(["preview", pendingPreviewId].concat(excludeAi ? ["--exclude-ai"] : []));
        pendingPreviewId = "";
        previewProcess.running = true;
    }
    function previewNavigate(delta) {
        let next = selected + delta;
        if (next >= 0 && next < items.length)
            openPreview(next);
        maybeLoadMore();
    }
    onPreviewOpenChanged: {
        if (!previewOpen) {
            pendingPreviewId = "";
            if (previewProcess.running && !waitingDownloadId) previewProcess.running = false;
            position(true);
            viewport.forceActiveFocus();
        }
    }
    function savePreference(key, value) {
        preferenceQueue.push([key, value]);
        drainPreferences();
    }
    function drainPreferences() {
        if (preferencesProcess.running || !preferenceQueue.length)
            return;
        preferencesProcess.command = worker(["preferences"].concat(preferenceQueue.shift()));
        preferencesProcess.running = true;
    }
    function favorite(index) {
        let item = items[index];
        if (!item || !item.path)
            return;
        localItems = localItems.map(row => row.path === item.path ? Object.assign({}, row, {
                favorite: !row.favorite
            }) : row);
        savePreference("favorites", item.path);
        filter();
        focusBrowser();
    }
    function setMode(value) {
        mode = value;
        savePreference("mode", value);
        focusBrowser();
        Qt.callLater(function () {
            position(false);
        });
    }
    function switchSource(value) {
        sourceTab = value;
        sourceNotice = "";
        favoritesOnly = false;
        searchField.text = "";
        message = "";
        filter();
        focusBrowser();
        if (value === "local")
            reloadCatalog();
        if (value !== "local") {
            remoteItems = [];
            remotePage = 1;
            remoteLastPage = 1;
            remoteTopic.currentIndex = value === "nasa" ? 1 : 0;
            remoteSort.currentIndex = 0;
            filter();
            search(1, true);
        }
    }
    function reloadCatalog() {
        if (sourceTab !== "local")
            return;
        if (preferencesProcess.running || preferenceQueue.length) {
            catalogDelay.restart();
            return;
        }
        if (!catalogProcess.running)
            catalogProcess.running = true;
    }
    function scheduleSearch() {
        if (online)
            remoteSearchDelay.restart();
    }
    function maybeLoadMore() {
        if (!online || searchProcess.running || remoteLoadFailed || remotePage >= remoteLastPage || pendingSearchPage)
            return;
        let near = !items.length || (previewOpen ? selected >= items.length - 6 : (views.item && views.item.nearEnd ? views.item.nearEnd() : false));
        if (near)
            search(remotePage + 1);
    }
    function search(page, force) {
        let signature = JSON.stringify([sourceTab, remoteTopic.currentIndex, searchField.text, remoteSort.currentIndex, categoryBox.currentIndex, purityMask, safeSearch, excludeAi, colorFilter, resolutionField.text, ratioField.text, pixabayCategory.currentIndex]);
        if (page === 1 && !force && signature === lastSearchSignature && remoteItems.length && !remoteLoadFailed)
            return;
        if (searchProcess.running) {
            pendingSearchPage = page;
            pendingSearchForce = !!force;
            if (page === 1)
                searchProcess.running = false;
            return;
        }
        if (sourceTab === "wallhaven" && purityMask === "000") {
            remoteItems = [];
            remoteLastPage = remotePage = 1;
            remoteLoadFailed = true;
            message = "Vink minimaal één inhoudscategorie aan";
            filter();
            return;
        }
        if (page === 1) {
            lastSearchSignature = signature;
            remoteSeed = "";
        }
        remoteLoadFailed = false;
        activeSearchPage = page;
        message = "";
        let topic = (sourceTab === "nasa" ? ["", "nebula", "galaxy", "earth", "moon", "mars", "jupiter"] : (videoSource ? ["", "nature", "ocean", "space", "abstract", "rain", "clouds", "city night", "fire", "particles", "forest", "snow"] : ["", "nature", "landscape", "space", "abstract", "minimalism", "architecture", "cyberpunk", "digital art", "video game", "movie", "car", "fantasy", "retro", "animal"]))[remoteTopic.currentIndex] || "";
        let query = [searchField.text.trim(), topic].filter(Boolean).join(" ");
        let parameters = ["search", "--source", sourceTab, "--query", query, "--page", String(page), "--sort", ["toplist", "date_added", "random", "favorites", "views"][remoteSort.currentIndex] || "toplist", "--categories", ["111", "100", "010", "001"][categoryBox.currentIndex], "--purity", sourceTab === "wallhaven" ? purityMask : (safeSearch ? "100" : "111"), "--color", hasRemoteColors ? colorFilter : "", "--atleast", resolutionField.visible ? resolutionField.text.trim() : "", "--ratios", ratioField.visible ? ratioField.text.trim() : "", "--seed", page > 1 ? remoteSeed : "", "--category", pixabayLike ? (pixabayCategories[pixabayCategory.currentIndex] || "") : ""];
        if (excludeAi) parameters.push("--exclude-ai");
        searchProcess.command = worker(parameters);
        searchProcess.running = true;
    }
    function applyChosen() {
        if (busy || !items.length)
            return;
        showMessage("");
        operationLabel = chosen.path ? "Wallpaper instellen…" : "Download voorbereiden…";
        operationStage = chosen.path ? "apply" : "metadata";
        operationPercent = -1;
        if (chosen.path)
            applyPath(chosen.path);
        else {
            pendingApply = true;
            requestDownload(chosen.id);
        }
    }
    function downloadChosen() {
        if (busy || !chosen.id)
            return;
        pendingApply = false;
        showMessage("");
        operationLabel = "Download voorbereiden…";
        operationStage = "metadata";
        operationPercent = -1;
        requestDownload(chosen.id);
    }
    function requestDownload(identifier, ready) {
        // A pending HD preview already downloads these exact bytes. Reuse its
        // published file instead of racing it with a second full-size request.
        if (!ready && previewProcess.running && activePreviewId === identifier) {
            waitingDownloadId = identifier;
            operationStage = "download";
            operationLabel = "Volledige afbeelding laden…";
            return;
        }
        downloadProcess.command = worker(["download", identifier].concat(excludeAi ? ["--exclude-ai"] : []));
        downloadProcess.running = true;
    }
    function downloadAt(index) {
        if (busy || !items[index] || !items[index].id)
            return;
        selected = index;
        if (views.item && views.item.pause)
            views.item.pause();
        showMessage("");
        downloadChosen();
    }
    function applyAt(index) {
        if (busy || !items[index]) return;
        selected = index;
        if (views.item && views.item.pause) views.item.pause();
        applyChosen();
    }
    function operationProgress(event) {
        if (event.event !== "progress") return;
        operationStage = event.stage;
        operationPercent = event.percent === undefined ? -1 : event.percent;
        operationLabel = event.label + (operationPercent >= 0 ? " " + operationPercent + "%" : "");
    }
    function canRemove(item) {
        // Een actieve video mag weg: de vorige foto komt dan terug.
        return !!item.path && (item.path !== currentPath || item.type === "video");
    }
    // Eerste klik vraagt bevestiging, tweede klik (binnen 5 s) gooit weg.
    property string confirmRemovePath: ""
    function removeAt(index) {
        let item = items[index];
        if (busy || !item || !item.path)
            return;
        selected = index;
        if (views.item && views.item.pause)
            views.item.pause();
        if (!canRemove(item)) {
            showMessage("Deze wallpaper is in gebruik; kies eerst een andere");
            return;
        }
        if (confirmRemovePath !== item.path) {
            confirmRemovePath = item.path;
            confirmRemoveTimer.restart();
            showMessage("Nog een keer klikken (of Delete) om “" + (item.displayName || item.name) + "” naar de prullenbak te verplaatsen");
            return;
        }
        confirmRemovePath = "";
        showMessage("");
        operationLabel = "Naar prullenbak…";
        removeProcess.command = item.id ? worker(["remove", item.id]) : worker(["trash", item.path]);
        removeProcess.running = true;
    }
    function applyPath(path) {
        showMessage("");
        operationLabel = "Wallpaper instellen…";
        operationStage = "apply";
        operationPercent = -1;
        applyProcess.command = worker(["apply", path]);
        applyProcess.running = true;
    }
    // Bewegende videokaarten: loopjes worden één voor één gemaakt (backend.py
    // clip) en daarna onthouden; de kaart vraagt er zelf om als hij mag spelen.
    property bool livePreviews: true
    property var clips: ({})
    property var clipQueue: []
    property var clipFailed: ({})
    function clipFor(item) {
        return item && item.path ? (clips[item.path] || "") : "";
    }
    function requestClip(item) {
        if (!livePreviews || !item || !item.path || item.type !== "video" || clips[item.path] || clipFailed[item.path] || clipQueue.indexOf(item.path) >= 0)
            return;
        // Nieuwste wens eerst: wat je nu bekijkt gaat voor wat al voorbij is.
        clipQueue = [item.path].concat(clipQueue).slice(0, 6);
        nextClip();
    }
    function nextClip() {
        if (clipProcess.running || !clipQueue.length)
            return;
        let path = clipQueue[0];
        clipQueue = clipQueue.slice(1);
        clipProcess.clipPath = path;
        clipProcess.command = worker(["clip", path]);
        clipProcess.running = true;
    }
    function thumbnailFor(item) {
        return thumbnails[item.path] || thumbnails[item.id] || ({});
    }
    function handleCatalog(event) {
        if (event.event === "catalog") {
            localItems = event.items;
            if (event.sources) setSources(event.sources);
            folder = event.folder;
            currentPath = event.current;
            if (!catalogInitialized) {
                mode = event.settings.mode;
                sortMode = event.settings.sort || "color";
                pickerLayout = event.settings.layout || ({});
                backdropEnabled = event.settings.backdrop !== false;
                livePreviews = event.settings.livePreviews !== false;
                excludeAi = event.settings.excludeAi === true;
                hiddenSources = event.settings.hiddenSources || [];
                catalogInitialized = true;
            }
            filter();
            console.log("Kingstra picker catalog:", localItems.length, "items in", Date.now() - startedMs, "ms");
        } else if (event.event === "thumbnail") {
            let next = Object.assign({}, thumbnails);
            next[event.path] = event;
            thumbnails = next;
        } else if (event.event === "tags") {
            localItems = localItems.map(item => item.path === event.path ? Object.assign({}, item, {
                    tags: event.tags || [],
                    tagAliases: event.tagAliases || [],
                    source: event.source || item.source
                }) : item);
            tagsUpdated = true;
        } else if (event.event === "ready") {
            if (sourceTab === "local" && (sortMode === "color" || tagsUpdated))
                filter();
            tagsUpdated = false;
        } else if (event.event === "error")
            showMessage(event.message);
    }
    function setSources(sources) {
        extraSources = sources;
    }
    function searchTag(tag) {
        previewOpen = false;
        remoteTopic.currentIndex = 0;
        searchField.text = tag;
        if (online) search(1, true);
        else filter();
        focusBrowser();
    }
    function saveKey(source, key) {
        if (credentialBusy) return;
        credentialsMessage = "";
        pendingCredential = {provider: source, key: key};
        credentialProcess.command = worker(["credential"]);
        credentialProcess.running = true;
    }
    function copyColor(hex) {
        if (!/^#[0-9a-fA-F]{6}$/.test(hex)) return;
        Quickshell.execDetached(["wl-copy", hex]);
        showMessage("Gekopieerd: " + hex);
    }
    function readPalette() {
        let data = parse(paletteFile.text());
        paletteGroups = data.groups || [
            {
                label: "Tokens",
                colors: data.colors || []
            }
        ];
    }

    IpcHandler {
        target: "picker"
        function close(): void {
            root.close();
        }
        function view(mode: string): void {
            if (["hex", "slices", "wall", "mosaic", "coverflow", "orbit", "fan"].includes(mode))
                root.setMode(mode);
        }
        function move(delta: int): void {
            root.navigate(delta);
        }
        function scroll(columns: int): void {
            root.navigateColumns(columns);
        }
        function trace(enabled: bool): void {
            if (views.item && views.item.trace)
                views.item.trace(enabled);
        }
        function samples(): string {
            return JSON.stringify(views.item && views.item.frameSamples ? views.item.frameSamples : []);
        }
        function browse(query: string): void {
            if (root.sourceTab !== "wallhaven") root.switchSource("wallhaven");
            root.favoritesOnly = false;
            searchField.text = query;
            root.search(1);
        }
        function colour(hue: int): void {
            root.localHue = hue;
            root.filter();
        }
        function tab(id: string): void {
            if (root.allSources.some(source => source.id === id))
                root.switchSource(id);
        }
        function media(kind: string): void {
            if (["all", "static", "video"].includes(kind)) {
                root.mediaFilter = kind;
                root.filter();
            }
        }
        function openPreview(): void {
            root.openPreview(root.selected);
        }
        function current(): void {
            root.sourceTab = "local";
            root.localHue = -1;
            root.filter();
            root.selected = Math.max(0, root.items.findIndex(item => item.path === root.currentPath));
            root.position(false);
        }
        function inspect(): string {
            return JSON.stringify({
                monitor: root.screen.name,
                mode: root.mode,
                sort: root.sortMode,
                source: root.sourceTab,
                mediaFilter: root.mediaFilter,
                chosenType: root.chosen.type,
                count: root.items.length,
                selected: root.selected,
                chosen: root.chosen.name,
                current: root.currentPath,
                filter: root.localHue,
                remoteColor: root.colorFilter,
                purity: root.purityMask,
                safeSearch: root.safeSearch,
                excludeAi: root.excludeAi,
                credentials: root.extraSources.map(source => ({id: source.id, configured: source.configured})),
                availableSources: root.allSources.map(source => source.id),
                externalSource: root.externalSource,
                credentialsOpen: root.credentialsOpen,
                credentialMessage: root.credentialsMessage,
                notice: root.sourceNotice,
                backdrop: root.backdropEnabled,
                backdropSource: wallpaperBackdrop.source,
                imagePalette: root.selectedPalette,
                tags: root.selectedTags,
                previewZoom: previewPane.zoom,
                previewPan: previewPane.panPosition,
                previewMessage: root.previewMessage,
                chosenId: root.chosen.id,
                chosenPath: root.chosen.path,
                chosenFavorite: root.chosen.favorite,
                page: root.remotePage,
                lastPage: root.remoteLastPage,
                preview: root.previewOpen,
                previewLoading: root.previewLoading,
                previewSource: root.previewSource,
                previewInfo: root.previewInfo,
                keyboardFocus: "OnDemand",
                viewport: {
                    x: viewport.mapToItem(null, 0, 0).x,
                    y: viewport.mapToItem(null, 0, 0).y,
                    width: viewport.width,
                    height: viewport.height
                },
                motion: views.item && views.item.inspect ? views.item.inspect() : {},
                operation: root.operationLabel,
                operationPercent: root.operationPercent,
                busy: root.busy,
                loading: root.loading,
                message: root.message
            });
        }
    }
    Process {
        id: catalogProcess
        command: root.worker(["catalog"])
        running: true
        stdout: SplitParser {
            onRead: data => root.handleCatalog(root.parse(data))
        }
        onExited: code => {
            if (code !== 0 && !root.message)
                root.showMessage("Je collectie kon niet worden geladen. Probeer opnieuw.");
        }
    }
    Process {
        id: preferencesProcess
        onExited: code => {
            if (code !== 0)
                root.message = "Instelling opslaan mislukt";
            Qt.callLater(root.drainPreferences);
            Qt.callLater(root.finishClose);
        }
    }
    Process {
        id: credentialProcess
        stdinEnabled: true
        onStarted: {
            write(JSON.stringify(root.pendingCredential) + "\n");
            root.pendingCredential = ({});
        }
        stdout: SplitParser {
            onRead: line => {
                let event = root.parse(line);
                if (event.event === "providers") {
                    root.setSources(event.sources);
                    root.credentialsMessage = "Sleutelinstelling opgeslagen";
                } else if (event.event === "error") root.credentialsMessage = event.message;
            }
        }
        onExited: code => {
            if (code !== 0 && !root.credentialsMessage) root.credentialsMessage = "Opslaan is niet gelukt";
            if (code === 0 && root.online) Qt.callLater(function() { root.search(1, true); });
            Qt.callLater(root.finishClose);
        }
    }
    Process {
        id: searchProcess
        stdout: SplitParser {
            onRead: data => {
                let event = root.parse(data);
                if (event.event === "thumbnail")
                    root.handleCatalog(event);
                if (event.event === "error") {
                    root.message = event.message;
                    if (event.needsKey) root.credentialsOpen = true;
                    root.remoteLoadFailed = true;
                }
                if (event.event === "search") {
                    if (root.pendingSearchPage === 1)
                        return;
                    let append = event.page > 1;
                    if (append) {
                        let ids = ({});
                        root.remoteItems.forEach(item => ids[item.id] = true);
                        root.remoteItems = root.remoteItems.concat(event.items.filter(item => !ids[item.id]));
                    } else
                        root.remoteItems = event.items;
                    root.sourceNotice = event.notice || "";
                    root.remotePage = event.page;
                    root.remoteLastPage = event.lastPage;
                    root.remoteSeed = event.seed || "";
                    root.filter(append);
                    if (!append && root.online && root.mode !== "wall") {
                        let rows = root.mode === "hex" ? Math.max(1, Math.min(5, root.pickerLayout.hexRows || 2)) : (root.mode === "mosaic" ? 2 : 1);
                        root.selected = Math.min(root.items.length - 1, Math.floor((root.pickerLayout.hexCols || 9) / 2) * rows);
                        Qt.callLater(function () {
                            root.position(false);
                        });
                    }
                }
            }
        }
        onExited: code => {
            if (code !== 0)
                root.remoteLoadFailed = true;
            if (code !== 0 && !root.pendingSearchPage && !root.message)
                root.showMessage(root.sourceName + " kon niet worden geladen. Probeer opnieuw.");
            if (root.pendingSearchPage) {
                let page = root.pendingSearchPage, force = root.pendingSearchForce;
                root.pendingSearchPage = 0;
                root.pendingSearchForce = false;
                Qt.callLater(function () {
                    root.search(page, force);
                });
            }
        }
    }
    Process {
        id: previewProcess
        stdout: SplitParser {
            onRead: data => {
                let event = root.parse(data);
                root.handleAiExclusion(event);
                if (root.waitingDownloadId === root.activePreviewId) root.operationProgress(event);
                if (event.event === "preview" && event.id === root.waitingDownloadId) {
                    root.waitingDownloadId = "";
                    root.requestDownload(event.id, true);
                }

                if (event.event === "error" && root.previewOpen && root.activePreviewId === root.chosen.id)
                    root.previewMessage = event.message;
                if (event.event === "preview" && root.previewOpen && event.id === root.chosen.id) {
                    root.previewInfo = event;
                    root.previewSource = event.url;
                    root.remoteItems = root.remoteItems.map(item => item.id === event.id ? Object.assign({}, item, {tags: event.tags || [], credit: event.uploader || "", license: event.license || ""}) : item);
                    root.filter(true);
                    root.previewMessage = "";
                }
            }
        }
        onExited: code => {
            if (root.waitingDownloadId && root.waitingDownloadId === root.activePreviewId) {
                root.waitingDownloadId = "";
                root.showMessage("Afbeelding laden mislukt. Probeer opnieuw.");
                Qt.callLater(root.finishClose);
            }
            if (code !== 0 && root.previewOpen && root.activePreviewId === root.chosen.id && !root.previewMessage)
                root.previewMessage = "Preview laden mislukt. Probeer opnieuw.";
            Qt.callLater(root.drainPreview);
        }
    }
    Process {
        id: downloadProcess
        stdout: SplitParser {
            onRead: data => {
                let event = root.parse(data);
                root.handleAiExclusion(event);
                root.operationProgress(event);
                if (event.event === "error")
                    root.showMessage(event.message);
                if (event.event === "download") {
                    root.remoteItems = root.remoteItems.map(item => item.id === event.id ? Object.assign({}, item, {
                            path: event.path,
                            tags: event.tags || item.tags || []
                        }) : item);
                    root.filter();
                    root.showMessage("Opgeslagen in je wallpapercollectie");
                    if (root.pendingApply)
                        root.applyPath(event.path);
                }
            }
        }
        onExited: code => {
            if (code !== 0 && !root.message)
                root.showMessage("Downloaden mislukt. Probeer opnieuw.");
            Qt.callLater(root.finishClose);
        }
    }
    Process {
        id: removeProcess
        stdout: SplitParser {
            onRead: data => {
                let event = root.parse(data);
                root.operationProgress(event);
                if (event.event === "error")
                    root.showMessage(event.message);
                if (event.event === "wallpaper-set" && event.path)
                    root.currentPath = event.path;
                if (event.event === "removed") {
                    if (!event.id && root.previewOpen)
                        root.previewOpen = false;
                    root.localItems = root.localItems.filter(item => item.path !== event.path);
                    root.remoteItems = root.remoteItems.map(item => item.id === event.id ? Object.assign({}, item, {
                            path: event.remaining || ""
                        }) : item);
                    root.filter();
                    root.showMessage("Naar de prullenbak verplaatst");
                }
            }
        }
        onExited: Qt.callLater(root.finishClose)
    }
    Process {
        id: clipProcess
        property string clipPath: ""
        stdout: SplitParser {
            onRead: data => {
                let event = root.parse(data);
                if (event.event === "clip" && event.path && event.url) {
                    let next = Object.assign({}, root.clips);
                    next[event.path] = event.url;
                    root.clips = next;
                } else if (event.event === "error") {
                    // Geen melding: de kaart blijft gewoon stilstaan.
                    let failed = Object.assign({}, root.clipFailed);
                    failed[clipProcess.clipPath] = true;
                    root.clipFailed = failed;
                }
            }
        }
        onExited: Qt.callLater(root.nextClip)
    }
    Process {
        id: applyProcess
        stdout: SplitParser {
            onRead: data => {
                let event = root.parse(data);
                root.operationProgress(event);
                if (event.event === "error")
                    root.showMessage(event.message);
                if (event.event === "wallpaper-set") root.currentPath = event.path;
                if (event.event === "applied") {
                    root.currentPath = event.path;
                    root.showMessage("Wallpaper ingesteld");
                }
            }
        }
        onExited: code => {
            if (code !== 0 && !root.message)
                root.showMessage("Wallpaper instellen mislukt. Probeer opnieuw.");
            Qt.callLater(root.finishClose);
        }
    }
    FileView {
        id: paletteFile
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/kingstra/state/matugen-palette.json"
        preload: true
        watchChanges: true
        onLoaded: root.readPalette()
        onFileChanged: reload()
    }
    Timer {
        interval: 2000
        running: root.paletteOpen
        repeat: true
        onTriggered: paletteFile.reload()
    }
    Timer {
        id: confirmRemoveTimer
        interval: 5000
        onTriggered: {
            if (root.confirmRemovePath && root.message.startsWith("Nog een keer klikken"))
                root.showMessage("");
            root.confirmRemovePath = "";
        }
    }
    Timer {
        id: localSearchDelay
        interval: 150
        onTriggered: root.filter()
    }
    Timer {
        id: catalogDelay
        interval: 100
        onTriggered: root.reloadCatalog()
    }
    Timer {
        id: remoteSearchDelay
        interval: 400
        onTriggered: root.search(1)
    }
    Timer {
        interval: 250
        repeat: true
        running: root.online
        onTriggered: root.maybeLoadMore()
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(c.surface.r, c.surface.g, c.surface.b, Math.max(0.9, Math.min(1, ThemeConfig.popupOpacity)))
        MouseArea {
            anchors.fill: parent
            onClicked: root.focusBrowser()
        }
    }
    WallpaperBackdrop {
        id: wallpaperBackdrop
        anchors.fill: parent
        source: root.thumbnailFor(root.chosen).backdrop || root.chosen.backdrop || ""
        veil: c.surface
        shown: root.backdropEnabled
    }
    // Waaier schermvullend (zoals skwd-wall v2): de kaarten liggen over het
    // hele scherm met de punt aan de rechterrand; kop, zoekbalk en knoppen
    // zweven erboven op een zachte schaduw. Andere weergaven blijven in hun vak.
    readonly property bool fanFullscreen: mode === "fan" && !externalSource
    Item {
        id: fanStage
        objectName: "fan-stage"
        anchors.fill: parent
        visible: root.fanFullscreen
    }
    Rectangle {
        visible: root.fanFullscreen
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: Math.min(parent.height * 0.36, 380)
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(c.surface.r, c.surface.g, c.surface.b, 0.88) }
            GradientStop { position: 0.55; color: Qt.rgba(c.surface.r, c.surface.g, c.surface.b, 0.55) }
            GradientStop { position: 1; color: Qt.rgba(c.surface.r, c.surface.g, c.surface.b, 0) }
        }
    }
    Rectangle {
        visible: root.fanFullscreen
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: Math.min(parent.height * 0.32, 340)
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(c.surface.r, c.surface.g, c.surface.b, 0) }
            GradientStop { position: 0.45; color: Qt.rgba(c.surface.r, c.surface.g, c.surface.b, 0.55) }
            GradientStop { position: 1; color: Qt.rgba(c.surface.r, c.surface.g, c.surface.b, 0.88) }
        }
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.max(24, Math.min(root.width, root.height) * 0.045)
        spacing: root.height < 850 ? 12 : 18

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                PickerText {
                    Layout.fillWidth: true
                    text: "Wallpapers"
                    font.pixelSize: 28
                    font.family: ThemeConfig.uiFont
                    font.bold: true
                    color: c.text
                }
                PickerText {
                    Layout.fillWidth: true
                    text: root.online ? root.sourceName + " ↗" : root.folder
                    font.pixelSize: 12
                    color: c.onSurfaceVariant
                    elide: Text.ElideMiddle
                    textFormat: Text.PlainText
                    MouseArea {
                        anchors.fill: parent
                        enabled: root.online
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Qt.openUrlExternally((root.allSources.find(source => source.id === root.sourceTab) || {}).url)
                    }
                }
            }
            PickerCombo {
                objectName: "source-selector"
                visible: root.width < 1450
                colors: c
                model: root.allSources.map(source => source.label + (source.externalOnly ? " ↗" : ""))
                currentIndex: Math.max(0, root.allSources.findIndex(source => source.id === root.sourceTab))
                onActivated: root.switchSource(root.allSources[currentIndex].id)
            }
            PickerButton {
                objectName: "sources-settings"
                colors: c
                text: "API-sleutels"
                selected: root.credentialsOpen
                onClicked: root.credentialsOpen = !root.credentialsOpen
            }
            PickerButton {
                colors: c
                text: "×"
                onClicked: root.close()
            }
        }
        Flow {
            Layout.fillWidth: true
            visible: root.width >= 1450
            spacing: 6
            Repeater {
                model: root.allSources
                PickerButton {
                    required property var modelData
                    objectName: "source-" + modelData.id
                    colors: c
                    text: modelData.label + (modelData.externalOnly ? " ↗" : "")
                    selected: root.sourceTab === modelData.id
                    onClicked: root.switchSource(modelData.id)
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            visible: !root.externalSource
            TextField {
                id: searchField
                objectName: "search"
                Layout.fillWidth: true
                Layout.preferredHeight: 36
                placeholderText: root.sourceTab === "local" ? "Zoeken in je collectie…" : (root.sourceInfo.tagSearch ? "Tag op " : "Zoeken op ") + root.sourceName + "…"
                color: c.text
                placeholderTextColor: c.onSurfaceVariant
                selectionColor: c.primary
                background: Rectangle {
                    color: c.surfaceContainer
                    radius: root.uiRadius
                }
                onTextChanged: {
                    if (root.sourceTab === "local")
                        localSearchDelay.restart();
                    else
                        root.scheduleSearch();
                }
                onAccepted: {
                    if (root.online)
                        root.search(1, true);
                    else
                        viewport.forceActiveFocus();
                }
            }
            PickerCombo {
                id: sortBox
                colors: c
                visible: root.sourceTab === "local"
                model: ["Kleur", "Nieuwste", "Naam"]
                currentIndex: Math.max(0, ["color", "date", "name"].indexOf(root.sortMode))
                onActivated: {
                    root.sortMode = ["color", "date", "name"][currentIndex];
                    root.savePreference("sort", root.sortMode);
                    root.filter();
                    root.focusBrowser();
                }
            }
            PickerCombo {
                id: mediaBox
                objectName: "media-filter"
                colors: c
                visible: root.sourceTab === "local"
                model: ["Foto’s en video’s", "Alleen foto’s", "Alleen video’s"]
                currentIndex: Math.max(0, ["all", "static", "video"].indexOf(root.mediaFilter))
                onActivated: {
                    root.mediaFilter = ["all", "static", "video"][currentIndex];
                    root.filter();
                    root.focusBrowser();
                }
            }
            PickerButton {
                colors: c
                text: "♥ Favorieten"
                visible: root.sourceTab === "local"
                selected: root.favoritesOnly
                onClicked: {
                    root.favoritesOnly = !root.favoritesOnly;
                    root.filter();
                }
            }
            PickerButton {
                colors: c
                text: "↻"
                visible: root.sourceTab === "local"
                available: !catalogProcess.running
                onClicked: root.reloadCatalog()
            }
            PickerButton {
                colors: c
                text: "Zoeken"
                visible: root.online
                onClicked: root.search(1, true)
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            visible: !root.externalSource
            PickerCombo {
                id: remoteSort
                objectName: "remote-sort"
                visible: root.sourceTab === "wallhaven" || root.pixabayLike
                colors: c
                model: root.pixabayLike ? ["Populair", "Nieuwste"] : ["Populair", "Nieuwste", "Willekeurig", "Favorieten", "Bekeken"]
                onActivated: root.scheduleSearch()
            }
            PickerCombo {
                id: categoryBox
                visible: root.sourceTab === "wallhaven"
                colors: c
                model: ["Alle hoofdcategorieën", "Algemeen", "Anime", "Personen"]
                onActivated: root.scheduleSearch()
            }
            PickerCombo {
                id: remoteTopic
                objectName: "remote-topic"
                visible: root.online
                colors: c
                implicitWidth: 225
                displayText: "Zoekonderwerp: " + currentText
                ToolTip.visible: hovered
                ToolTip.text: "Voegt een zoekwoord toe; dit zijn geen categorieën van de bron."
                model: root.sourceTab === "nasa" ? ["Alle onderwerpen", "Nevels", "Sterrenstelsels", "Aarde", "Maan", "Mars", "Jupiter"] : root.videoSource ? ["Alle onderwerpen", "Natuur", "Oceaan", "Ruimte", "Abstract", "Regen", "Wolken", "Stad bij nacht", "Vuur", "Deeltjes", "Bos", "Sneeuw"] : ["Alle onderwerpen", "Natuur", "Landschappen", "Ruimte", "Abstract", "Minimalisme", "Architectuur", "Cyberpunk", "Digitale kunst", "Games", "Films", "Auto’s", "Fantasy", "Retro", "Dieren"]
                onActivated: root.scheduleSearch()
            }
            Row {
                visible: root.sourceTab === "wallhaven"
                spacing: 8
                Repeater {
                    model: ["SFW", "Sketchy", "NSFW"]
                    PickerCheckBox {
                        required property string modelData
                        required property int index
                        objectName: "purity-" + index
                        colors: c
                        text: modelData
                        checked: root.wallhavenPurity[index]
                        onToggled: {
                            let next = root.wallhavenPurity.slice();
                            next[index] = checked;
                            root.wallhavenPurity = next;
                            root.scheduleSearch();
                        }
                    }
                }
            }
            PickerCheckBox {
                objectName: "pixabay-safe"
                visible: root.pixabayLike
                colors: c
                text: "Veilig zoeken"
                checked: root.safeSearch
                onToggled: {
                    root.safeSearch = checked;
                    root.scheduleSearch();
                }
            }
            PickerCheckBox {
                objectName: "exclude-ai"
                colors: c
                text: "Geen AI"
                ToolTip.visible: hovered
                ToolTip.text: "Sluit AI-bronmarkeringen en beschikbare AI-tags uit. Niet elke bron levert volledige labels."
                checked: root.excludeAi
                onToggled: {
                    root.excludeAi = checked;
                    root.savePreference("excludeAi", String(checked));
                    root.filter();
                    if (root.online) root.scheduleSearch();
                }
            }
            PickerCombo {
                id: pixabayCategory
                objectName: "pixabay-category"
                visible: root.pixabayLike
                colors: c
                model: ["Alle categorieën", "Achtergronden", "Mode", "Natuur", "Wetenschap", "Onderwijs", "Gevoelens", "Gezondheid", "Mensen", "Religie", "Plaatsen", "Dieren", "Industrie", "Computers", "Eten", "Sport", "Vervoer", "Reizen", "Gebouwen", "Zakelijk", "Muziek"]
                onActivated: root.scheduleSearch()
            }
            TextField {
                id: resolutionField
                objectName: "remote-resolution"
                visible: root.sourceTab === "wallhaven" || root.sourceTab === "commons" || root.sourceTab === "pixabay"
                width: 160
                height: 36
                placeholderText: "Min. 2560x1440"
                color: c.text
                placeholderTextColor: c.onSurfaceVariant
                onEditingFinished: root.scheduleSearch()
                background: Rectangle {
                    color: c.surfaceContainer
                    radius: root.uiRadius
                }
            }
            TextField {
                id: ratioField
                objectName: "remote-ratio"
                visible: root.sourceTab === "wallhaven"
                width: 110
                height: 36
                placeholderText: "Ratio 16x9"
                color: c.text
                placeholderTextColor: c.onSurfaceVariant
                onEditingFinished: root.scheduleSearch()
                background: Rectangle {
                    color: c.surfaceContainer
                    radius: root.uiRadius
                }
            }
            PickerButton {
                visible: root.sourceTab === "local" || root.hasRemoteColors
                objectName: root.sourceTab === "local" ? "local-colour-all" : "remote-colour-all"
                colors: c
                text: "Alle kleuren"
                selected: root.sourceTab === "local" ? root.localHue < 0 : !root.colorFilter
                onClicked: {
                    if (root.sourceTab === "local") {
                        root.localHue = -1;
                        root.filter();
                    } else {
                        root.colorFilter = "";
                        root.scheduleSearch();
                    }
                    root.focusBrowser();
                }
            }
            Row {
                visible: root.sourceTab === "local" || root.hasRemoteColors
                spacing: 8
                height: 36
                Repeater {
                    model: root.sourceTab === "local" ? root.localColors : root.wallhavenColors
                    PickerColourChip {
                        required property string modelData
                        required property int index
                        readonly property int hue: index === 12 ? 99 : index
                        objectName: root.sourceTab === "local" ? "local-colour-" + hue : "remote-colour-" + modelData
                        y: 4
                        fill: "#" + modelData
                        outline: c.text
                        label: root.colorNames[index]
                        selected: root.sourceTab === "local" ? root.localHue === hue : root.colorFilter === modelData
                        onClicked: {
                            if (root.sourceTab === "local") {
                                root.localHue = root.localHue === hue ? -1 : hue;
                                root.filter();
                            } else {
                                root.colorFilter = root.colorFilter === modelData ? "" : modelData;
                                root.scheduleSearch();
                            }
                            root.focusBrowser();
                        }
                    }
                }
            }
        }
        PickerText {
            Layout.fillWidth: true
            visible: root.online && !root.externalSource && (!!root.sourceNotice || !!root.safetyNote || !!root.aiNote)
            text: [root.sourceNotice, root.safetyNote, root.aiNote].filter(Boolean).join(" · ")
            color: c.onSurfaceVariant
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            visible: !root.externalSource
            spacing: 8
            Repeater {
                model: [
                    {
                        key: "slices",
                        label: "Slices"
                    },
                    {
                        key: "hex",
                        label: "Hexagons"
                    },
                    {
                        key: "wall",
                        label: "Raster"
                    },
                    {
                        key: "mosaic",
                        label: "Mozaïek"
                    },
                    {
                        key: "coverflow",
                        label: "Coverflow"
                    },
                    {
                        key: "orbit",
                        label: "Orbit"
                    },
                    {
                        key: "fan",
                        label: "Waaier"
                    }
                ]
                PickerButton {
                    required property var modelData
                    objectName: "mode-" + modelData.key
                    colors: c
                    text: modelData.label
                    selected: root.mode === modelData.key
                    onClicked: root.setMode(modelData.key)
                }
            }
        }
        Item {
            id: viewport
            Layout.fillWidth: true
            Layout.fillHeight: true
            focus: true
            clip: true
            readonly property int hexRows: Math.max(1, Math.min(5, root.pickerLayout.hexRows || 2))
            Keys.onLeftPressed: root.navigateColumns(-1)
            Keys.onRightPressed: root.navigateColumns(1)
            Keys.onUpPressed: root.navigateVertical(-1)
            Keys.onDownPressed: root.navigateVertical(1)
            Keys.onReturnPressed: {
                if (root.externalSource)
                    Qt.openUrlExternally(root.sourceInfo.url);
                else if (root.online)
                    root.openPreview(root.selected);
                else
                    root.applyChosen();
            }
            Keys.onEnterPressed: {
                if (root.externalSource)
                    Qt.openUrlExternally(root.sourceInfo.url);
                else if (root.online)
                    root.openPreview(root.selected);
                else
                    root.applyChosen();
            }
            Keys.onEscapePressed: root.close()
            Keys.onPressed: event => {
                if (event.key === Qt.Key_F && root.sourceTab === "local") {
                    root.favorite(root.selected);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Delete && root.items.length) {
                    root.removeAt(root.selected);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Space && root.sourceTab === "local" && root.items.length) {
                    // Spatie: eigen foto of video groot bekijken/afspelen.
                    root.openPreview(root.selected);
                    event.accepted = true;
                }
            }
            Loader {
                id: views
                // Waaier: naar het schermvullende vlak onder de knoppen.
                parent: root.fanFullscreen ? fanStage : viewport
                anchors.fill: parent
                sourceComponent: root.mode === "wall" ? gridComponent : carouselComponent
                onLoaded: Qt.callLater(function () {
                    root.position(false);
                })
            }
            PickerText {
                anchors.centerIn: parent
                visible: root.items.length === 0 && !root.externalSource
                text: root.loading ? "Wallpapers laden…" : (root.message || (root.sourceTab === "local" ? "Geen wallpapers gevonden" : "Geen resultaten"))
                color: c.onSurfaceVariant
                font.pixelSize: 18
            }
            Column {
                anchors.centerIn: parent
                width: Math.min(620, parent.width - 40)
                spacing: 20
                visible: root.externalSource
                PickerText {
                    width: parent.width
                    text: root.sourceInfo.notice || ""
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    color: c.text
                    font.pixelSize: 18
                }
                PickerButton {
                    objectName: "external-source-open"
                    anchors.horizontalCenter: parent.horizontalCenter
                    colors: c
                    text: "Open " + root.sourceName + " ↗"
                    onClicked: Qt.openUrlExternally(root.sourceInfo.url)
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 7
            visible: !root.externalSource
            WallpaperPalette {
                objectName: "image-palette"
                Layout.fillWidth: true
                colors: c
                swatches: root.selectedPalette
                onCopied: hex => root.copyColor(hex)
            }
            PickerTagBar {
                objectName: "image-tags"
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(55, implicitHeight)
                visible: root.selectedTags.length > 0
                clip: true
                colors: c
                values: root.selectedTags
                onPicked: tag => root.searchTag(tag)
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            visible: !root.externalSource
            PickerButton {
                colors: c
                text: "←"
                available: root.items.length > 1
                onClicked: root.navigateColumns(-1)
            }
            PickerButton {
                colors: c
                text: "→"
                available: root.items.length > 1
                onClicked: root.navigateColumns(1)
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                PickerText {
                    Layout.fillWidth: true
                    text: root.chosen.displayName || root.chosen.name || ""
                    elide: Text.ElideMiddle
                    color: c.text
                    font.pixelSize: 15
                    font.bold: true
                    textFormat: Text.PlainText
                }
                PickerText {
                    text: root.items.length ? (root.selected + 1) + " / " + root.items.length + "   ·   " + (root.thumbnailFor(root.chosen).dimensions || root.chosen.dimensions || root.chosen.type || "") : ""
                    color: c.onSurfaceVariant
                    font.pixelSize: 12
                }
            }
            PickerText {
                visible: root.online
                text: root.remoteItems.length + " resultaten"
                color: c.onSurfaceVariant
            }
            PickerButton {
                objectName: "remote-retry"
                colors: c
                text: "Opnieuw laden"
                visible: root.online && root.remoteLoadFailed
                onClicked: root.search(root.activeSearchPage || 1)
            }
            PickerButton {
                colors: c
                text: "Vergroten"
                visible: root.online
                available: !!root.chosen.id
                onClicked: root.openPreview(root.selected)
            }
            PickerButton {
                colors: c
                text: "♥"
                visible: root.sourceTab === "local"
                selected: root.chosen.favorite === true
                available: root.items.length > 0
                onClicked: root.favorite(root.selected)
            }
            PickerButton {
                colors: c
                text: root.chosen.path ? "Opgeslagen" : "Downloaden"
                visible: root.online
                available: !root.busy && !!root.chosen.id && !root.chosen.path
                onClicked: root.downloadChosen()
            }
            PickerButton {
                colors: c
                text: root.busy ? root.operationButtonLabel : "Instellen"
                selected: true
                available: !root.busy && root.items.length > 0
                onClicked: root.applyChosen()
            }
        }
        RowLayout {
            Layout.fillWidth: true
            PickerText {
                text: (root.busy ? root.operationLabel : root.message) || (root.externalSource ? "Enter opent " + root.sourceName + " in je browser    Esc sluiten" : (root.sourceTab === "local" ? "Klik of Enter instellen    ← → kiezen    F favoriet    Esc sluiten" : "Klik of Enter bekijken    Scroll voor meer resultaten    Esc sluiten"))
                color: c.onSurfaceVariant
                font.pixelSize: 12
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
            PickerText {
                text: root.loading ? "Laden…" : ""
                color: c.onSurfaceVariant
                font.pixelSize: 12
            }
            PickerButton {
                colors: c
                text: "Matugen tokens"
                selected: root.paletteOpen
                onClicked: root.paletteOpen = !root.paletteOpen
            }
        }
    }

    Component {
        id: carouselComponent
        WallpaperCarousel {
            controller: root
            colors: c
        }
    }
    Component {
        id: gridComponent
        GridView {
            id: grid
            anchors.fill: parent
            readonly property int columns: Math.max(2, Math.floor(width / 290))
            cellWidth: width / columns
            cellHeight: cellWidth * 0.62
            model: tileModel
            cacheBuffer: cellHeight
            reuseItems: true
            clip: true
            property real wheelGoal: 0
            function scrollInput(event) {
                event.accepted = true;
                let angle = event.angleDelta.y || event.angleDelta.x;
                let pixels = event.pixelDelta ? (event.pixelDelta.y || event.pixelDelta.x) : 0;
                let gesture = event.phase !== undefined && event.phase !== Qt.NoScrollPhase;
                let continuous = pixels && (!angle || gesture);
                let delta = continuous ? -pixels : -angle / (120 * root.wheelFactor) * cellHeight;
                let maximum = Math.max(0, contentHeight - height);
                if (!gridWheel.running) wheelGoal = contentY;
                wheelGoal = Math.max(0, Math.min(maximum, wheelGoal + delta));
                gridWheel.stop();
                if (continuous) contentY = wheelGoal;
                else {
                    gridWheel.from = contentY;
                    gridWheel.to = wheelGoal;
                    gridWheel.start();
                }
            }
            WheelHandler {
                target: null
                blocking: true
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => grid.scrollInput(event)
            }
            NumberAnimation {
                id: gridWheel
                target: grid
                property: "contentY"
                duration: 180
                easing.type: Easing.OutCubic
            }
            onDraggingChanged: {
                if (dragging) gridWheel.stop();
            }
            onContentYChanged: {
                if (!count || root.previewOpen)
                    return;
                let first = Math.max(0, Math.floor((contentY + 1) / cellHeight) * columns);
                let last = Math.min(count - 1, Math.ceil((contentY + height - 1) / cellHeight) * columns - 1);
                if (root.selected < first || root.selected > last)
                    root.selected = Math.min(count - 1, first + root.selected % columns);
            }
            function positionSelected() {
                gridWheel.stop();
                positionViewAtIndex(root.selected, GridView.Contain);
                wheelGoal = contentY;
            }
            function nearEnd() {
                return contentY + height > contentHeight - cellHeight * 2;
            }
            function inspect() {
                return {
                    contentY: contentY,
                    contentHeight: contentHeight,
                    rowHeight: cellHeight,
                    targetY: wheelGoal,
                    moving: gridWheel.running,
                    columns: columns,
                    selectionPoint: selectionPoint()
                };
            }
            function selectionPoint() {
                return {
                    x: (root.selected % columns + 0.5) * cellWidth,
                    y: (Math.floor(root.selected / columns) + 0.5) * cellHeight - contentY
                };
            }
            delegate: WallpaperCard {
                required property int index
                width: grid.cellWidth - 12
                height: grid.cellHeight - 12
                itemData: root.items[index] || ({})
                remote: root.online
                actionBusy: root.busy
                removable: root.canRemove(itemData)
                confirmingRemove: !!itemData.path && root.confirmRemovePath === itemData.path
                shaderSource: root.cardShader
                vertexSource: root.cardVertexShader
                thumbnail: root.thumbnailFor(itemData)
                colors: c
                selected: root.selected === index
                fontFamily: root.uiFont
                current: !!itemData.path && itemData.path === root.currentPath
                livePreviews: root.livePreviews
                liveAllowed: root.selected === index
                clipSource: root.clipFor(itemData)
                onClipRequested: root.requestClip(itemData)
                onPicked: root.activate(index)
                onApplyRequested: root.applyAt(index)
                onDownloadRequested: root.downloadAt(index)
                onRemoveRequested: root.removeAt(index)
                onFavoriteRequested: root.favorite(index)
            }
        }
    }
    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        onActivated: {
            if (root.credentialsOpen)
                root.credentialsOpen = false;
            else if (root.previewOpen)
                root.previewOpen = false;
            else if (root.paletteOpen)
                root.paletteOpen = false;
            else
                root.close();
        }
    }
    WallpaperPreview {
        id: previewPane
        objectName: "preview"
        anchors.fill: parent
        z: 100
        controller: root
        colors: c
        visible: root.previewOpen
    }
    Rectangle {
        visible: root.paletteOpen
        anchors {
            right: parent.right
            top: parent.top
            bottom: parent.bottom
            margins: 32
        }
        width: Math.min(520, root.width - 64)
        radius: 20
        color: c.surfaceContainer
        border.color: c.primary
        MouseArea {
            anchors.fill: parent
        }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            RowLayout {
                PickerText {
                    text: "Matugen tokens"
                    font.pixelSize: 20
                    color: c.text
                    Layout.fillWidth: true
                }
                PickerButton {
                    colors: c
                    text: "×"
                    onClicked: root.paletteOpen = false
                }
            }
            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                Column {
                    width: parent.width
                    spacing: 18
                    Repeater {
                        model: root.paletteGroups
                        Column {
                            required property var modelData
                            width: parent.width
                            spacing: 6
                            PickerText {
                                text: parent.modelData.label
                                color: c.text
                                font.bold: true
                            }
                            Repeater {
                                model: parent.modelData.colors
                                Row {
                                    required property var modelData
                                    spacing: 10
                                    Rectangle {
                                        width: 26
                                        height: 24
                                        radius: 5
                                        color: parent.modelData.hex || parent.modelData.color || "transparent"
                                    }
                                    PickerText {
                                        text: parent.modelData.key + "  " + (parent.modelData.hex || "")
                                        color: c.text
                                        font.pixelSize: 11
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    PickerSources {
        anchors.fill: parent
        z: 200
        visible: root.credentialsOpen
        controller: root
        colors: c
    }

}
