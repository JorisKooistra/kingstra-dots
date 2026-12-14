import QtQuick
import QtQuick.Controls
import "PickerLogic.js" as Logic

Item {
    id: card
    required property var itemData
    required property var colors
    property string shape: "wall"
    property bool selected: false
    property bool current: false
    property var thumbnail: ({})
    property url shaderSource: ""
    property url vertexSource: ""
    property real curveX: 0
    property real curveViewportWidth: 0
    property real curveAmount: 0
    // Waaier: (hoek onder, hoek boven, punt x, punt y), zie WallpaperCarousel.
    property vector4d wedge: Qt.vector4d(0, 0, 0, 0)
    property real wedgeReach: 1
    readonly property bool fanShape: shape === "fan"
    // Ankerpunt voor naam/knoppen: op de middellijn van de punt.
    readonly property real fanMid: (wedge.x + wedge.y) / 2
    readonly property real fanRadius: Math.max(0, wedge.z) * (Math.abs(wedge.y - wedge.x) > 0.3 ? 0.5 : 0.72)
    readonly property point fanAnchor: Qt.point(wedge.z - fanRadius * Math.cos(fanMid), wedge.w + fanRadius * Math.sin(fanMid))
    property bool interactiveHover: true
    property bool remote: false
    property bool actionBusy: false
    property bool removable: false
    property bool confirmingRemove: false
    readonly property int actionSize: width < 150 ? (shape === "hex" ? 24 : 26) : 32
    // Eigen collectie: alleen de prullenbakknop.
    readonly property int actionCount: remote ? (itemData.path ? 3 : 2) : 1
    readonly property int actionRows: width < 150 && shape !== "hex" ? actionCount : 1
    readonly property int actionsHeight: actionRows * actionSize + (actionRows - 1) * 4
    readonly property bool hovered: interactiveHover && (input.containsMouse || applyButton.hovered || downloadButton.hovered || removeButton.hovered)
    readonly property bool highlighted: selected || hovered
    readonly property bool captionVisible: highlighted || current || itemData.favorite === true
    property string fontFamily: "Sans Serif"
    // Bewegende kaart (idee uit skwd-wall v2): de host bepaalt welke kaarten
    // mogen spelen (gekozen + buren); bij hover speelt een videokaart ook.
    property bool livePreviews: true
    property bool liveAllowed: false
    property url clipSource: ""
    // Schermvullende Waaier: de gekozen kaart laadt het origineel op
    // schermmaat (na een korte rustpauze), tot dan blijft de thumbnail staan.
    property url fullSource: ""
    property url fullLoaded: ""
    readonly property bool liveWanted: livePreviews && isVideo && !remote && !!itemData.path && (liveAllowed || hovered)
    // Pas na een korte rustpauze starten: bij snel scrollen geen decoders
    // aanmaken en weer weggooien voor elke kaart die voorbijkomt.
    property bool liveActive: false
    signal clipRequested
    signal picked
    signal favoriteRequested
    signal applyRequested
    signal downloadRequested
    signal removeRequested
    readonly property string imageSource: thumbnail.thumb || itemData.thumb || ""
    readonly property bool isVideo: itemData.type === "video"
    function inspect() {
        return {
            source: imageSource,
            image: image.status,
            full: fullLoaded.toString(),
            fullReady: fullReady,
            fullSize: Qt.size(fullImage.implicitWidth, fullImage.implicitHeight),
            live: liveActive,
            clip: clipSource.toString(),
            liveOpacity: liveEffect.opacity,
            shader: effect.status,
            log: effect.log,
            width: width,
            height: height
        };
    }
    function bend(x) {
        if (!curveViewportWidth)
            return 0;
        let normalized = (curveX + x - curveViewportWidth / 2) / (curveViewportWidth / 2);
        return -normalized * normalized * curveAmount;
    }

    // The image texture goes straight into the shape shader: no offscreen
    // layers, Canvas masks or full-size original images per card.
    Image {
        id: image
        visible: false
        source: card.imageSource
        asynchronous: true
        cache: true
        sourceSize.width: 768
        sourceSize.height: 480
    }
    Image {
        id: fullImage
        visible: false
        source: card.fullLoaded
        asynchronous: true
        cache: false
        // Alleen de hoogte: de breedte volgt de verhouding van het beeld.
        sourceSize.height: Math.min(2160, Math.ceil(card.height))
    }
    onFullSourceChanged: {
        fullDelay.stop();
        if (!fullSource.toString())
            fullLoaded = "";
        else if (fullSource.toString() !== fullLoaded.toString())
            fullDelay.restart();
    }
    Timer {
        id: fullDelay
        interval: 220
        onTriggered: card.fullLoaded = card.fullSource
    }
    readonly property bool fullReady: !!fullLoaded.toString() && fullImage.status === Image.Ready
    readonly property Image stillImage: fullReady ? fullImage : image
    Image {
        id: placeholder
        visible: false
        source: "data:image/svg+xml," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="1" height="1"><rect width="1" height="1" fill="' + String(card.colors.surfaceContainerHigh) + '"/></svg>')
    }
    ShaderEffect {
        id: effect
        anchors.fill: parent
        visible: image.status === Image.Ready || placeholder.status === Image.Ready
        property var source: card.stillImage.status === Image.Ready ? card.stillImage : placeholder
        property vector2d cardSize: Qt.vector2d(width, height)
        readonly property real sourceAspect: Math.max(1, card.stillImage.implicitWidth) / Math.max(1, card.stillImage.implicitHeight)
        readonly property real targetAspect: Math.max(1, width) / Math.max(1, height)
        property vector2d cropScale: Qt.vector2d(Math.min(1, targetAspect / sourceAspect), Math.min(1, sourceAspect / targetAspect))
        property color accent: card.colors.primary
        property real shapeKind: card.fanShape ? 3 : card.shape === "hex" ? 2 : (card.shape === "slices" ? 1 : 0)
        property real borderWidth: card.highlighted ? 3 : (card.current ? 1 : 0)
        property real imageOpacity: card.highlighted ? 1 : 0.8
        property vector4d curveParams: Qt.vector4d(card.curveX, card.curveViewportWidth, card.curveAmount, 0)
        property vector4d wedge: card.wedge
        property real wedgeReach: card.wedgeReach
        mesh: GridMesh {
            resolution: card.curveViewportWidth ? Qt.size(12, 6) : Qt.size(1, 1)
        }
        fragmentShader: card.shaderSource
        vertexShader: card.vertexSource
    }
    onLiveWantedChanged: {
        if (liveWanted)
            liveDelay.restart();
        else {
            liveDelay.stop();
            liveActive = false;
        }
    }
    Timer {
        id: liveDelay
        interval: 280
        onTriggered: {
            card.liveActive = card.liveWanted;
            if (card.liveActive && !card.clipSource.toString())
                card.clipRequested();
        }
    }
    Loader {
        id: clipLoader
        // Blijft staan tot de kaart weer helemaal is teruggefaded.
        active: !!card.clipSource.toString() && (card.liveActive || liveEffect.opacity > 0.001)
        // Niet onzichtbaar maken: de video moet nog getekend worden naar de
        // textuur; hideSource in WallpaperCardClip houdt hem zelf verborgen.
        asynchronous: true
        source: "WallpaperCardClip.qml"
        onLoaded: item.source = Qt.binding(() => card.clipSource)
    }
    // Zelfde vormshader als hierboven, met het videoloopje als bron; vloeit
    // over het stilstaande frame heen in plaats van het hard te vervangen.
    ShaderEffect {
        id: liveEffect
        anchors.fill: parent
        opacity: card.liveActive && !!clipLoader.item && clipLoader.item.ready && !clipLoader.item.failed ? 1 : 0
        visible: opacity > 0.001 && !!clipLoader.item
        Behavior on opacity {
            NumberAnimation {
                duration: 320
                easing.type: Easing.InOutQuad
            }
        }
        // Loader kan al Ready melden terwijl item nog null is (live gezien).
        property var source: clipLoader.item ? clipLoader.item.texture : placeholder
        property vector2d cardSize: Qt.vector2d(width, height)
        // Loopjes zijn altijd 960×540 (16:9), zie backend.py make_clip.
        readonly property real targetAspect: Math.max(1, width) / Math.max(1, height)
        property vector2d cropScale: Qt.vector2d(Math.min(1, targetAspect / (16 / 9)), Math.min(1, (16 / 9) / targetAspect))
        property color accent: effect.accent
        property real shapeKind: effect.shapeKind
        property real borderWidth: effect.borderWidth
        property real imageOpacity: effect.imageOpacity
        property vector4d curveParams: effect.curveParams
        property vector4d wedge: effect.wedge
        property real wedgeReach: effect.wedgeReach
        mesh: GridMesh {
            resolution: card.curveViewportWidth ? Qt.size(12, 6) : Qt.size(1, 1)
        }
        fragmentShader: card.shaderSource
        vertexShader: card.vertexSource
    }
    MouseArea {
        id: input
        width: card.width
        y: Math.min(0, card.bend(0), card.bend(card.width))
        height: card.height - y
        hoverEnabled: true
        containmentMask: QtObject {
            function contains(point: point): bool {
                if (card.fanShape)
                    return Logic.wedgeContains(point.x, point.y + input.y, card.wedge, card.wedgeReach * Math.hypot(card.width, card.height));
                return Logic.contains(card.shape, point.x, point.y + input.y - card.bend(point.x), card.width, card.height);
            }
        }
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.RightButton)
                card.favoriteRequested();
            else
                card.picked();
        }
        // The first click has already activated this picture. A double click
        // must not submit a second download or wallpaper change.
        onDoubleClicked: event => event.accepted = true
        Grid {
            x: card.fanShape ? card.fanAnchor.x - width / 2 : (card.width - width) / 2
            y: card.fanShape ? card.fanAnchor.y - height - 26 - input.y : 10 + card.bend(card.width / 2) - input.y
            columns: card.width < 150 && card.shape !== "hex" ? 1 : card.actionCount
            spacing: 4
            // Keep the centre of small cards clickable. The persistent footer
            // and preview provide the same actions when inline icons won't fit.
            visible: (card.remote || !!card.itemData.path) && card.height > 2 * (10 + card.actionsHeight) + 16 && (card.hovered || card.selected) && (!card.fanShape || card.wedgeReach > 0.95)
            PickerIconButton {
                id: applyButton
                visible: card.remote
                width: card.actionSize
                height: width
                objectName: "wallpaper-apply"
                colors: card.colors
                icon: "apply"
                label: card.current ? "Al ingesteld" : "Instellen"
                available: !card.actionBusy && !card.current
                selected: card.current
                onClicked: card.applyRequested()
            }
            PickerIconButton {
                id: downloadButton
                visible: card.remote
                width: card.actionSize
                height: width
                objectName: "wallpaper-download"
                colors: card.colors
                icon: card.itemData.path ? "check" : "download"
                label: card.itemData.path ? "Opgeslagen in je collectie" : "Downloaden"
                available: !card.actionBusy && !card.itemData.path
                onClicked: card.downloadRequested()
            }
            PickerIconButton {
                id: removeButton
                width: card.actionSize
                height: width
                objectName: "wallpaper-remove"
                colors: card.colors
                icon: "trash"
                label: !card.removable ? "Deze wallpaper is actief" : (card.confirmingRemove ? "Nog een keer: echt naar prullenbak" : "Naar prullenbak")
                visible: !!card.itemData.path
                selected: card.confirmingRemove
                available: !card.actionBusy && card.removable
                onClicked: card.removeRequested()
            }
        }
    }

    // Video's herken je zonder te hoveren aan een rond afspeelteken.
    Rectangle {
        objectName: "video-badge"
        visible: card.isVideo && card.width > 70 && !(card.remote && card.shape === "hex" && (card.hovered || card.selected)) && (!card.fanShape || (card.highlighted && card.wedgeReach > 0.95))
        width: card.width < 150 ? 24 : 30
        height: width
        radius: width / 2
        x: card.fanShape ? card.fanAnchor.x - width / 2 : card.shape === "hex" ? (card.width - width) / 2 : 12
        y: card.fanShape ? card.fanAnchor.y - height / 2 : (card.shape === "hex" ? 18 : 12) - card.bend(x + width / 2)
        color: Qt.rgba(card.colors.surface.r, card.colors.surface.g, card.colors.surface.b, 0.82)
        border.width: card.highlighted ? 1 : 0
        border.color: card.colors.primary
        Text {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: 1
            text: "▶"
            color: card.colors.primary
            font.pixelSize: parent.width * 0.42
        }
    }
    Rectangle {
        x: card.fanShape ? card.fanAnchor.x - width / 2 : (card.width - width) / 2
        y: card.fanShape ? card.fanAnchor.y + 22 : card.height - height - (card.shape === "hex" ? 20 : 14) + card.bend(card.width / 2)
        width: Math.min(card.width - 32, caption.implicitWidth + 24, card.fanShape ? 360 : 100000)
        height: 28
        radius: 10
        color: card.colors.surface
        visible: card.captionVisible && (!card.fanShape || (card.highlighted && card.wedgeReach > 0.95))
        Text {
            id: caption
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width - 16)
            text: (card.current ? "✓  " : "") + (card.itemData.favorite ? "♥  " : "") + (card.isVideo ? "▶  " : "") + (card.itemData.displayName || card.itemData.name)
            textFormat: Text.PlainText
            color: card.colors.text
            elide: Text.ElideMiddle
            font.pixelSize: 11
            font.family: card.fontFamily
        }
    }
}
