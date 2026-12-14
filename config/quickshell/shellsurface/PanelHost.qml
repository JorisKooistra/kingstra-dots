import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../WindowRegistry.js" as Registry

Item {
    id: root
    required property var hostWindow
    required property var anchorItem

    property string sourceEntryId: ""
    property string visualEntryId: ""
    property bool open: sourceEntryId !== ""
    property real openProgress: open ? 1.0 : 0.0
    readonly property bool hovered: panelHover.hovered
    onSourceEntryIdChanged: {
        // Paneel van een module die uit staat (Instellingen › Modules): niet openen.
        if (sourceEntryId !== "" && !ShellModules.panelAllowed(sourceEntryId)) {
            sourceEntryId = "";
            return;
        }
        if (sourceEntryId !== "tophover") stickyTopHover = false;
        if (sourceEntryId !== holdEntryId) holdEntryId = "";
        if (sourceEntryId !== "") {
            visualClearTimer.stop();
            visualEntryId = sourceEntryId;
            // Ook hier de focus doorschuiven, niet alleen in
            // onActiveFocusChanged: bij een tweede keer openen heeft de host de
            // focus meestal nog van de vorige keer, dus dat signaal blijft uit
            // en zou het zoekveld leeg laten. callLater wacht tot de Loader
            // zijn inhoud heeft geplaatst.
            if (sourceEntryId === "launcher" || sourceEntryId === "clipboard" || sourceEntryId === "gaming" || sourceEntryId === "windows" || sourceEntryId === "menu" || sourceEntryId === "snap" || sourceEntryId === "capture" || sourceEntryId === "switcher" || sourceEntryId === "share") Qt.callLater(focusContent);
        } else {
            visualClearTimer.restart();
        }
        syncActiveWidgetState();
    }
    // Het controlecentrum (tophover) sluit bij hover-openen zodra de muis
    // weggaat. Geopend met een klik of het menu, of zodra je erin klikt,
    // blijft het open tot Esc of een klik ernaast.
    property bool stickyTopHover: false
    readonly property bool isCentered: sourceEntryId === "settings" && !ThemeConfig.barRailEnabled
    readonly property bool railOnRight: ThemeConfig.barRailEdge === "right"
    readonly property bool stripOnBottom: ThemeConfig.barStatusStripEdge === "bottom"

    // Anker van de triggerende bar-knop (host-coords), gezet door ShellSurface.
    // Panelen groeien vanuit dit punt i.p.v. uit een vaste schermhoek.
    property real anchorX: 0
    property real anchorY: 0
    readonly property int gap: 10
    // Breedte van de dunne omlijning rechts/onder, zodat panelen er niet
    // onder wegschuiven. ShellChrome is de eigenaar van dat getal.
    readonly property int borderW: (anchorItem && anchorItem.shellBorderWidth !== undefined)
        ? anchorItem.shellBorderWidth : 0
    readonly property int railW: ThemeConfig.barRailEnabled ? ThemeConfig.barRailWidth : 0
    // Gezet door ShellSurface: kwam het verzoek uit de tweede rail aan de
    // overkant? Dan groeit het paneel aan die kant uit de omlijsting.
    property bool fromSecondRail: false
    readonly property bool secondRailActive: fromSecondRail && anchorItem !== null
        && anchorItem.secondRailEnabled === true
    // Wat panelen links en rechts vrij moeten laten (rails of dunne rand).
    readonly property int leftReserve: (anchorItem && anchorItem.leftRailReserve !== undefined)
        ? anchorItem.leftRailReserve : ((ThemeConfig.barRailEnabled && !railOnRight) ? railW : 0)
    readonly property int rightReserve: (anchorItem && anchorItem.rightRailReserve !== undefined)
        ? anchorItem.rightRailReserve : ((ThemeConfig.barRailEnabled && railOnRight) ? railW : borderW)
    readonly property int stripH: (anchorItem && anchorItem.stripHeight !== undefined)
        ? anchorItem.stripHeight : ThemeConfig.barStatusStripHeight
    readonly property int stripTopH: ThemeConfig.barStatusStripEnabled && !stripOnBottom ? stripH : 0
    readonly property int stripBotH: ThemeConfig.barStatusStripEnabled && stripOnBottom ? stripH : 0
    // Edge-panelen groeien uit de schermomlijsting. Met een rail groeien alle
    // reguliere widgets uit de zijkant; zonder rail vallen ze terug op de strip.
    function isWidgetEntry(entryId) {
        return entryId === "tophover"
            || entryId === "battery"
            || entryId === "network"
            || entryId === "volume"
            || entryId === "music"
            || entryId === "focustime"
            || entryId === "monitors"
            || entryId === "performance"
            || entryId === "quicksettings"
            || entryId === "audiomedia"
            || entryId === "gaming"
            || entryId === "power"
            || entryId === "notifications"
            || entryId === "calendar"
            || entryId === "clipboard"
            || entryId === "windows"
            || entryId === "phone"
            || entryId === "koppeling"
            || entryId === "settings";
    }
    function isRailEntry(entryId) {
        return ThemeConfig.barRailEnabled && isWidgetEntry(entryId);
    }
    function isStripEntry(entryId) {
        return ThemeConfig.barStatusStripEnabled
            && (entryId === "calendar"
                || entryId === "monitors"
                || entryId === "gaming"
                || entryId === "settings"
                || entryId === "clipboard"
                || entryId === "windows"
                || (!ThemeConfig.barRailEnabled
                    && (entryId === "battery"
                        || entryId === "network"
                        || entryId === "volume"
                        || entryId === "music"
                        || entryId === "quicksettings"
                        || entryId === "audiomedia"
                        || entryId === "power")));
    }
    function edgeFor(entryId) {
        if (entryId === "tophover") return "top";
        // Launcher en klembord zijn beide zoekflows. Ze groeien uit dezelfde
        // onderrand en vormen zo één herkenbare Quickshell-taal, in plaats van
        // dat het klembord als een los zijpaneel naast de rail voelt.
        if (entryId === "launcher" || entryId === "clipboard" || entryId === "menu" || entryId === "snap" || entryId === "capture" || entryId === "switcher" || entryId === "share") return "bottom";
        if (isRailEntry(entryId)) return (railOnRight !== secondRailActive) ? "right" : "left";
        if (isStripEntry(entryId)) return stripOnBottom ? "bottom" : "top";
        return "";
    }
    // Alleen panelen met tekstinvoer hebben een focusgrab nodig. Bij de
    // overige panelen zou de grab botsen met de legacy focus-afhandeling
    // in qs_manager.sh en het paneel meteen weer sluiten.
    readonly property bool needsKeyboard: sourceEntryId === "launcher" || sourceEntryId === "clipboard" || sourceEntryId === "gaming" || sourceEntryId === "windows" || sourceEntryId === "menu" || sourceEntryId === "snap" || sourceEntryId === "capture" || sourceEntryId === "switcher" || sourceEntryId === "share"
    readonly property bool fromStrip: ThemeConfig.barStatusStripEnabled && !stripOnBottom
                                      && anchorY < stripH + 4
    readonly property string visualEdge: edgeFor(visualEntryId)
    readonly property bool visualFromEdge: visualEdge !== ""
    readonly property bool visualVerticalEdge: visualEdge === "top" || visualEdge === "bottom"
    readonly property bool visualHorizontalEdge: visualEdge === "left" || visualEdge === "right"
    readonly property bool visualFromBottom: visualEdge === "bottom"
    readonly property real visualEdgeBlobProgress: visualFromEdge
        ? (visualVerticalEdge
            ? _clamp(height / Math.max(1, panelHeight(visualEntryId)), 0, 1)
            : _clamp(width / Math.max(1, panelWidth(visualEntryId)), 0, 1))
        : 0
    readonly property real visualContentProgress: visualFromEdge
        ? _clamp((visualEdgeBlobProgress - 0.10) / 0.90, 0, 1)
        : 1
    function _clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }

    // Een railpaneel dat vlak boven de onderrand eindigt, lag net
    // binnen de SDF-blend van de omlijsting: de vormen smolten half samen en
    // de accentrand maakte daar een knikje (rechtsonder bij Snelle
    // instellingen). Komt het paneel binnen die afstand, dan landt het nu
    // vlak op de rand; de blend maakt er dan één nette holle boog van, net
    // als aan de railkant.
    readonly property int frameSnapDistance: 28
    function _sidePanelY(H) {
        let top = stripTopH + gap;
        return _clamp(anchorY - H / 2, top, Math.max(top, (hostWindow ? hostWindow.height : 1080) - H - stripBotH - borderW - gap));
    }
    readonly property string frameSnapSide: {
        if (!visualHorizontalEdge || !hostWindow || !anchorItem || !anchorItem.edgeBlobGroup) return "";
        let H = panelHeight(visualEntryId);
        let top = stripTopH + gap;
        let bot = Math.max(top, hostWindow.height - H - stripBotH - borderW - gap);
        let y = _sidePanelY(H);
        return y >= bot - frameSnapDistance ? "bottom" : "";
    }
    function syncActiveWidgetState() {
        Quickshell.execDetached([
            "sh",
            "-c",
            "printf '%s' \"$1\" > /tmp/qs_active_widget",
            "qs-active",
            root.sourceEntryId === "" ? "hidden" : root.sourceEntryId
        ]);
    }

    MatugenColors { id: mocha }

    Timer {
        id: visualClearTimer
        interval: ThemeConfig.durationToken("spatial") + 80
        repeat: false
        onTriggered: if (root.sourceEntryId === "") root.visualEntryId = ""
    }

    // De popups komen uit het legacy qs-master-venster en schalen hun interne
    // layout op Screen.width via WindowRegistry. Ze hebben dus een vaste maat
    // waarvoor ze ontworpen zijn; kregen ze minder, dan liep de inhoud over
    // elkaar heen en werd hij links weggeknipt. Diezelfde registry is hier de
    // bron van waarheid, zodat paneel en inhoud altijd overeenkomen.
    function registrySize(entryId) {
        if (!hostWindow) return null;
        let layout = Registry.getLayout(entryId, 0, 0, hostWindow.width, hostWindow.height,
                                        TouchProfile.windowScale, ThemeConfig.theme,
                                        ThemeConfig.barPosition);
        return layout ? layout : null;
    }

    // Ruimte die de chrome zelf inneemt; panelen mogen daar niet onder schuiven.
    readonly property int availableW: (hostWindow ? hostWindow.width : 1920) - leftReserve - rightReserve - gap * 2
    readonly property int availableH: (hostWindow ? hostWindow.height : 1080)
        - stripTopH - stripBotH - borderW - gap * 2

    // Een popup kan na het laden zelf een compacte maat opgeven. Dit is nodig
    // voor een widget met twee inhoudsvormen (zoals Network: radar tegenover
    // vier ethernetregels), zonder de shell aan een tijdelijk statebestand te
    // koppelen. Ontbreekt zo'n property, dan blijft WindowRegistry de bron.
    function contentPreferredSize(entryId, propertyName) {
        if (!contentReady(entryId)) return 0;
        let value = Number(contentLoader.item[propertyName]);
        return isNaN(value) || value <= 0 ? 0 : Math.round(value);
    }

    // Hoort de geladen inhoud echt bij dit paneel? Bij een wissel vanuit een
    // ander paneel (Snelle instellingen → Netwerk) is sourceEntryId al nieuw
    // terwijl de Loader nog het oude paneel vasthoudt, of even leeg is. Zonder
    // deze check las de host dan de maat van het oude paneel of viel hij
    // terug op de grote registrymaat, wat als een te groot paneel flitste.
    function contentReady(entryId) {
        let currentEntry = visualEntryId !== "" ? visualEntryId : sourceEntryId;
        return entryId === currentEntry
            && contentLoader.status === Loader.Ready
            && !!contentLoader.item
            && String(contentLoader.source) === String(sourceFor(entryId));
    }

    // Tijdens een wissel tussen panelen houdt de blob de oude maat vast tot
    // de nieuwe inhoud geladen is; daarna groeit hij in één beweging naar de
    // juiste maat in plaats van eerst naar een tussenmaat.
    property string holdEntryId: ""
    property int holdW: 0
    property int holdH: 0
    // Netwerkmodus die het vorige paneel meegaf (wifi/eth/bt). Wordt direct
    // na het laden op NetworkPopup gezet, zodat die niet eerst in de brede
    // radarvorm verschijnt en pas na het uitlezen van het modusbestand krimpt.
    property string pendingNetworkMode: ""

    function panelWidth(entryId) {
        if (entryId === holdEntryId && holdW > 0 && !contentReady(entryId)) return holdW;
        let contentWidth = contentPreferredSize(entryId, "preferredPanelWidth");
        if (contentWidth > 0) return Math.min(contentWidth, availableW);
        if (entryId === "launcher") return Math.min(540, availableW);
        if (entryId === "menu") return Math.min(560, availableW);
        if (entryId === "clipboard") return Math.min(680, availableW);
        if (entryId === "windows") return Math.min(620, availableW);
        if (entryId === "tophover") return Math.min(1060, availableW);
        if (entryId === "performance") return Math.min(380, availableW);
        if (entryId === "quicksettings") return Math.min(400, availableW);
        // "volume" en "music" zijn samengevoegd met Geluid & media: zelfde
        // paneel, zelfde maat.
        if (entryId === "audiomedia" || entryId === "volume" || entryId === "music") return Math.min(420, availableW);
        if (entryId === "gaming") return Math.min(720, availableW);
        if (entryId === "notifications") return Math.min(460, availableW);
        let reg = registrySize(entryId);
        if (reg) return Math.min(reg.w, availableW);
        return Math.min(460, availableW);
    }

    function panelHeight(entryId) {
        if (entryId === holdEntryId && holdH > 0 && !contentReady(entryId)) return holdH;
        let contentHeight = contentPreferredSize(entryId, "preferredPanelHeight");
        if (contentHeight > 0) return Math.min(contentHeight, availableH);
        if (entryId === "launcher") return Math.min(404, availableH);
        if (entryId === "menu") return Math.min(520, availableH);
        if (entryId === "clipboard") return Math.min(570, availableH);
        // De atlas heeft vaak maar enkele regels. Een hoge vaste popup liet
        // dan een betekenisloos donker vlak over; extra vensters scrollen.
        if (entryId === "windows") return Math.min(372, availableH);
        if (entryId === "tophover") return Math.min(560, availableH);
        // Was volle schermhoogte terwijl er maar een handvol meters in staat.
        if (entryId === "performance") return Math.min(430, availableH);
        if (entryId === "quicksettings") return Math.min(420, availableH);
        if (entryId === "audiomedia" || entryId === "volume" || entryId === "music") return Math.min(380, availableH);
        if (entryId === "gaming") return Math.min(560, availableH);
        if (entryId === "notifications") return Math.min(620, availableH);
        let reg = registrySize(entryId);
        if (reg) return Math.min(reg.h, availableH);
        return Math.min(620, availableH);
    }

    function sourceFor(entryId) {
        if (entryId === "launcher") return Qt.resolvedUrl("LauncherPanel.qml");
        if (entryId === "menu") return Qt.resolvedUrl("KingstraMenu.qml");
        if (entryId === "snap") return Qt.resolvedUrl("SnapLayoutPanel.qml");
        if (entryId === "capture") return Qt.resolvedUrl("CapturePanel.qml");
        if (entryId === "switcher") return Qt.resolvedUrl("WindowCarouselPanel.qml");
        if (entryId === "phone") return Qt.resolvedUrl("PhonePanel.qml");
        if (entryId === "koppeling") return Qt.resolvedUrl("KoppelingPanel.qml");
        if (entryId === "share") return Qt.resolvedUrl("SharePickerPanel.qml");
        if (entryId === "clipboard") return Qt.resolvedUrl("ClipboardPanel.qml");
        if (entryId === "windows") return Qt.resolvedUrl("WindowSwitcherPanel.qml");
        if (entryId === "tophover") return Qt.resolvedUrl("TopHoverWidget.qml");
        if (entryId === "battery") return Qt.resolvedUrl("../battery/BatteryPopup.qml");
        if (entryId === "focustime") return Qt.resolvedUrl("../focustime/FocusTimePopup.qml");
        if (entryId === "network") return Qt.resolvedUrl("../network/NetworkPopup.qml");
        // Het oude volumepaneel zit nu in Geluid & media; sneltoetsen,
        // qs_manager en de instellingen-app openen "volume" en komen daar uit.
        if (entryId === "volume") return Qt.resolvedUrl("AudioMediaPanel.qml");
        // Ook de muziekpopup zit nu in Geluid & media (kaart "Nu speelt").
        if (entryId === "music") return Qt.resolvedUrl("AudioMediaPanel.qml");
        if (entryId === "calendar") return Qt.resolvedUrl("../calendar/CalendarPopup.qml");
        if (entryId === "monitors") return Qt.resolvedUrl("../monitors/MonitorPopup.qml");
        if (entryId === "performance") return Qt.resolvedUrl("PerformanceDrawer.qml");
        if (entryId === "quicksettings") return Qt.resolvedUrl("QuickSettingsPanel.qml");
        if (entryId === "audiomedia") return Qt.resolvedUrl("AudioMediaPanel.qml");
        if (entryId === "gaming") return Qt.resolvedUrl("GamesPanel.qml");
        if (entryId === "settings") return Qt.resolvedUrl("../settings/SettingsPopup.qml");
        if (entryId === "power") return Qt.resolvedUrl("../power/PowerMenu.qml");
        if (entryId === "notifications") return Qt.resolvedUrl("../notifications/NotificationPopup.qml");
        return "";
    }

    // Positie: geankerd aan de triggerende knop. De rail-drawer (performance)
    // vult de volle hoogte naast de rail; strip-triggers groeien naar beneden
    // vanaf de strip op de knop-X; rail-triggers groeien naar rechts vanaf de
    // railrand op de knop-Y. Positie snapt (geen slide), grootte groeit.
    x: {
        if (!hostWindow) return 12;
        let entry = visualEntryId !== "" ? visualEntryId : sourceEntryId;
        let W = panelWidth(entry);
        let leftEdge = leftReserve;
        let rightEdge = hostWindow.width - rightReserve;
        if (visualEdge === "bottom" || visualEdge === "top")
            return Math.round((leftEdge + rightEdge - W) / 2);
        // Flush tegen de rail/omlijsting, net als de launcher onderaan: de
        // linker-/rechterkant van deze panelen is bewust vierkant (zie
        // PanelBackdrop) zodat de blob met de frame-blob samensmelt tot één
        // silhouet met één accentlijn. Met een gap ertussen tekenden paneel en
        // frame elk hun eigen accent → dubbele lijn langs de railkant.
        if (visualEdge === "left")
            return leftEdge;
        if (visualEdge === "right")
            return rightEdge - width;
        if (sourceEntryId === "settings")
            return Math.round((leftEdge + rightEdge - W) / 2);
        if (fromStrip)
            return _clamp(anchorX - W / 2, leftEdge + gap, rightEdge - W - gap);
        return railOnRight ? (rightEdge - W - gap) : (leftEdge + gap);
    }
    y: {
        if (!hostWindow) return 12;
        let entry = visualEntryId !== "" ? visualEntryId : sourceEntryId;
        let H = panelHeight(entry);
        // Onderrand vastzetten: naarmate height groeit schuift y omhoog.
        // Vlak tegen de schermrand: de launcher groeit uit de omlijning, dus
        // geen tussenruimte en hij dekt de rand in zijn eigen breedte af.
        if (visualEdge === "bottom") return hostWindow.height - height;
        if (visualEdge === "top") return stripTopH;
        if (sourceEntryId === "settings")
            return Math.max(stripTopH + gap, Math.round((hostWindow.height - borderW - H) / 2));
        if (visualEdge === "left" || visualEdge === "right") {
            if (frameSnapSide === "bottom") return hostWindow.height - H - stripBotH - borderW;
            return _sidePanelY(H);
        }
        if (fromStrip) return stripTopH + gap;
        let top = stripTopH + gap;
        let bot = hostWindow.height - H - gap - stripBotH - borderW;
        return _clamp(anchorY - 18, top, Math.max(top, bot));
    }
    width: visualVerticalEdge ? panelWidth(visualEntryId) : (open ? panelWidth(sourceEntryId) : 0)
    height: visualHorizontalEdge ? panelHeight(visualEntryId) : (open ? panelHeight(sourceEntryId) : 0)
    clip: false
    visible: open || width > 1 || height > 1
    // De host moet focus houden: zonder focus-item in deze surface geeft de
    // compositor er geen toetsenbordfocus aan en komt er helemaal niets meer
    // aan (ook Escape niet). Bij een paneel met tekstinvoer schuiven we de
    // focus daarna door naar de inhoud; `focus` hier blijft waar, alleen
    // `activeFocus` verhuist naar het zoekveld.
    focus: open
    // `open` en `needsKeyboard` hangen allebei van sourceEntryId af maar
    // updaten niet in dezelfde bindingstap: heel even is `open` waar terwijl
    // `needsKeyboard` nog niet is bijgewerkt, waardoor de host de focus van
    // het zoekveld afpakt en daarna laat vallen — niemand heeft hem dan nog.
    // Qt.callLater draait pas als alle bindingen gesetteld zijn, dus daar
    // leggen we de focus definitief bij de inhoud.
    // Zodra de host de focus krijgt schuift hij hem door naar de inhoud. Dat
    // is volgorde-onafhankelijk: of de inhoud nu vóór of ná het openen wordt
    // geladen, de focus belandt hoe dan ook bij het zoekveld. Geen lus: na
    // forceActiveFocus verliest de host zelf activeFocus.
    // Bewust sourceEntryId i.p.v. needsKeyboard: die afgeleide property is op
    // dit moment nog niet herberekend en leest dan false terwijl de bron al
    // "launcher" is, waardoor de focus nooit werd doorgegeven.
    onActiveFocusChanged: if (activeFocus && needsKeyboard) focusContent()

    function focusContent() {
        if (contentLoader.item)
            contentLoader.item.forceActiveFocus();
        // De eerste opening na een shell-herstart valt samen met het opbouwen
        // van het paneel en het scannen van de desktop-entries; de focus kan
        // daar nog tussenuit glippen, waardoor de eerste aanslagen verdwijnen.
        // Kort nachecken vangt dat af zonder permanent te pollen.
        focusRetry.restart();
    }

    Timer {
        id: focusRetry
        interval: 60
        repeat: true
        property int tries: 0
        onRunningChanged: if (running) tries = 0
        onTriggered: {
            tries += 1;
            let it = contentLoader.item;
            if (!root.open || !it || tries > 8) {
                stop();
                return;
            }
            if (!it.activeFocus)
                it.forceActiveFocus();
            else
                stop();
        }
    }
    opacity: visualFromEdge ? 1.0 : openProgress

    HoverHandler {
        id: panelHover
    }

    Behavior on openProgress {
        NumberAnimation {
            duration: ThemeConfig.durationToken("fast")
            easing.type: ThemeConfig.easingToken("standard")
        }
    }
    // Veren alleen als het paneel echt opengaat (vanaf ~0), vastgelegd bij
    // de start van de animatie. Dichtgaan zonder veer (doorschieten voorbij
    // 0 breekt de vorm), en een nieuwe doelmaat halverwege (inhoud geladen,
    // ander paneel) loopt rustig uit; anders stapelden veren zich op.
    property bool springWidth: false
    property bool springHeight: false
    Behavior on width {
        id: widthBehavior
        enabled: !root.visualVerticalEdge
        onTargetValueChanged: root.springWidth = targetValue > 1 && (root.width < 2 || (root.springWidth && widthAnim.running))
        NumberAnimation {
            id: widthAnim
            duration: root.springWidth ? ThemeConfig.durationToken("spring") : ThemeConfig.durationToken("spatial")
            easing.type: root.springWidth ? ThemeConfig.easingToken("spring") : ThemeConfig.easingToken("emphasized")
            easing.overshoot: ThemeConfig.springOvershoot
        }
    }
    Behavior on height {
        id: heightBehavior
        // Een nieuwe doelmaat tijdens het openen (inhoud net geladen) houdt
        // de veer; daarna, en bij dichtgaan, niet.
        onTargetValueChanged: root.springHeight = targetValue > 1 && (root.height < 2 || (root.springHeight && heightAnim.running))
        NumberAnimation {
            id: heightAnim
            // De launcher is primair toetsenbordgereedschap en moet meteen
            // bruikbaar voelen; de langere ruimtelijke animatie voegt daar
            // onnodig wachttijd aan toe.
            duration: root.visualEntryId === "launcher"
                ? ThemeConfig.durationToken("fast")
                : (root.springHeight ? ThemeConfig.durationToken("spring") : ThemeConfig.durationToken("spatial"))
            // Ook panelen uit de boven- of onderrand veren nu uit; de
            // launcher blijft snel en strak.
            easing.type: root.visualEntryId === "launcher" ? ThemeConfig.easingToken("standard")
                : (root.springHeight ? ThemeConfig.easingToken("spring") : ThemeConfig.easingToken("emphasized"))
            easing.overshoot: ThemeConfig.springOvershoot
        }
    }

    Keys.onEscapePressed: event => {
        root.sourceEntryId = "";
        event.accepted = true;
    }

    // Stable pure-QML panel surface. A future native blob can replace this
    // component without changing the host/entry API.
    PanelBackdrop {
        id: panelBackdrop

        open: root.visualFromEdge ? true : root.open
        mocha: mocha
        // Performance was hiervoor een volle-hoogte drawer met rechte hoeken;
        // hij is nu een gewoon paneel op knophoogte, net als de andere.
        squareCorners: false
        flushBottom: root.visualFromBottom
        edge: root.visualEdge
        frameSnap: root.frameSnapSide
        sideConnectorOverlap: root.visualHorizontalEdge ? root.gap + root.borderW / 4 : 0
        blobGroup: root.visualFromEdge && anchorItem ? anchorItem.edgeBlobGroup : null
        // Vulling en rand komen bij een native blob uit de shader, die één
        // schermbreed verloop over de hele groep sampelt. De overrides
        // hieronder zijn puur de fallback voor de Rectangle-variant (geen
        // afgeronde chrome-hoeken). Ze staan bewust uit zodra de blob actief
        // is: het zijn per-paneel kleursamples die anders bij elke frame van
        // de groei-animatie opnieuw berekend worden zonder iets te tekenen.
        readonly property bool blobActive: blobGroup !== null

        fillOverride: !blobActive && root.visualFromEdge && anchorItem
            ? Qt.rgba(anchorItem.barGradCenter.r, anchorItem.barGradCenter.g,
                      anchorItem.barGradCenter.b, 1.0)
            : "transparent"
        fillStartOverride: !blobActive && root.visualFromEdge && anchorItem
            ? Qt.rgba(anchorItem.edgeBlobFillStart.r, anchorItem.edgeBlobFillStart.g,
                      anchorItem.edgeBlobFillStart.b, 1.0)
            : "transparent"
        fillEndOverride: !blobActive && root.visualFromEdge && anchorItem
            ? Qt.rgba(anchorItem.edgeBlobFillEnd.r, anchorItem.edgeBlobFillEnd.g,
                      anchorItem.edgeBlobFillEnd.b, 1.0)
            : "transparent"
        bottomConnectorRadius: root.visualFromEdge && anchorItem ? anchorItem.cornerR : 0
        bottomConnectorLift: root.visualFromBottom && anchorItem ? anchorItem.shellBorderWidth : 0
        borderOverride: !blobActive && root.visualFromEdge && anchorItem
            ? Qt.rgba(anchorItem.barHueCenter.r, anchorItem.barHueCenter.g,
                      anchorItem.barHueCenter.b, anchorItem.chromeAccentAlpha)
            : "transparent"
        borderStartOverride: !blobActive && root.visualFromEdge && anchorItem
            ? Qt.rgba(anchorItem.edgeBlobHueStart.r, anchorItem.edgeBlobHueStart.g,
                      anchorItem.edgeBlobHueStart.b, anchorItem.chromeAccentAlpha)
            : "transparent"
        borderEndOverride: !blobActive && root.visualFromEdge && anchorItem
            ? Qt.rgba(anchorItem.edgeBlobHueEnd.r, anchorItem.edgeBlobHueEnd.g,
                      anchorItem.edgeBlobHueEnd.b, anchorItem.chromeAccentAlpha)
            : "transparent"
    }

    // Alleen de content wordt geknipt tijdens de reveal. De native blob-backdrop
    // moet buiten de host-bounds kunnen tekenen om met de schermrand te mengen.
    Item {
        anchors.fill: parent
        clip: true
        transform: Matrix4x4 {
            matrix: panelBackdrop.nativeDeformMatrix
        }

        // De blob vormt de buitenkant; deze zeer lichte binnenlaag bindt de
        // inhoud eraan. Hij is bewust onder alle popup-QML geplaatst, zodat
        // ieder paneel dezelfde diepte krijgt zonder individuele layouts of
        // hun interactiegebieden te veranderen.
        Rectangle {
            anchors.fill: parent
            color: "transparent"
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: Qt.rgba(mocha.surface0.r, mocha.surface0.g, mocha.surface0.b, 0.13) }
                GradientStop { position: 0.42; color: Qt.rgba(mocha.base.r, mocha.base.g, mocha.base.b, 0.025) }
                GradientStop { position: 1.0; color: Qt.rgba(mocha.surface0.r, mocha.surface0.g, mocha.surface0.b, 0.08) }
            }
        }

        Loader {
            id: contentLoader
            x: 0
            y: 0
            width: root.panelWidth(root.visualEntryId !== "" ? root.visualEntryId : root.sourceEntryId)
            height: root.panelHeight(root.visualEntryId !== "" ? root.visualEntryId : root.sourceEntryId)
            opacity: root.visualContentProgress
            active: root.sourceFor(root.visualEntryId !== "" ? root.visualEntryId : root.sourceEntryId) !== ""
            source: root.sourceFor(root.visualEntryId !== "" ? root.visualEntryId : root.sourceEntryId)

            // De focus moet naar het geladen paneel zelf (een FocusScope), niet
            // naar de Loader: die is zelf geen scope en houdt de focus dan vast
            // zonder hem door te geven, waardoor zelfs Escape niet meer aankomt.
            focus: root.open
            onLoaded: {
                let entry = root.visualEntryId !== "" ? root.visualEntryId : root.sourceEntryId;
                if (entry === "network" && root.pendingNetworkMode !== "" && item.activeMode !== undefined)
                    item.activeMode = root.pendingNetworkMode;
                root.pendingNetworkMode = "";
                // Panelen die per scherm iets bewaren (vastpinnen in de rail)
                // moeten weten op welk scherm ze openstaan.
                if (item.screenName !== undefined && root.hostWindow && root.hostWindow.screen)
                    item.screenName = root.hostWindow.screen.name;
                root.holdEntryId = "";
                if (root.open && root.needsKeyboard) root.focusContent();
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: ThemeConfig.durationToken("fast")
                    easing.type: ThemeConfig.easingToken("standard")
                }
            }
        }

        // Een paneel kan naar een ander paneel doorverwijzen (Snelle
        // instellingen of Geluid & media → muziekpaneel). Dat loopt via deze host, zodat de
        // wissel dezelfde blob-overgang krijgt als een klik op de rail.
        Connections {
            target: contentLoader.item
            ignoreUnknownSignals: true
            function onInteracted() {
                if (root.sourceEntryId === "tophover") root.stickyTopHover = true;
            }
            function onPanelSwitchRequested(entryId) {
                let next = String(entryId || "");
                // Instellingen opent als eigen venster; dit paneel sluit.
                if (next === "settings" || next.indexOf("settings:") === 0) {
                    let page = next.indexOf(":") > 0 ? next.split(":")[1] : "";
                    let args = ["bash", Quickshell.env("HOME") + "/.config/hypr/scripts/qs_manager.sh", "open", "settings"];
                    if (page !== "") args.push(page);
                    Quickshell.execDetached(args);
                    root.sourceEntryId = "";
                    return;
                }
                let current = root.visualEntryId !== "" ? root.visualEntryId : root.sourceEntryId;
                if (next !== "" && current !== "" && next !== current) {
                    root.holdW = root.panelWidth(current);
                    root.holdH = root.panelHeight(current);
                    root.holdEntryId = next;
                }
                let mode = contentLoader.item ? contentLoader.item.requestedNetworkMode : undefined;
                root.pendingNetworkMode = next === "network" && mode ? String(mode) : "";
                root.sourceEntryId = next;
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: root.sourceEntryId !== "" && contentLoader.status === Loader.Error
            radius: Math.min(8, ThemeConfig.styleWidgetRadius)
            color: "transparent"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 8
                Text {
                    text: "Dit paneel kon niet laden"
                    font.family: ThemeConfig.displayFont
                    font.pixelSize: 16
                    color: mocha.text
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                Text {
                    text: "Draai 'kingstra doctor' of 'kingstra restart' in een terminal. Onderdeel: " + root.sourceEntryId
                    font.family: ThemeConfig.uiFont
                    font.pixelSize: 12
                    color: mocha.subtext1
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                Item { Layout.fillHeight: true }
            }
        }
    }
}
