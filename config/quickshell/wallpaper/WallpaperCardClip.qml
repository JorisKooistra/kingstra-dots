import QtQuick
import QtMultimedia

// Bewegend loopje in een videokaart. Apart bestand: zonder qt6-multimedia
// faalt alleen deze Loader en blijft de kaart gewoon stilstaan.
// De video wordt niet zelf getekend: `texture` gaat de vormshader van de kaart
// in, zodat afgeronde hoeken, hexagons en de boog precies gelijk blijven.
Item {
    id: root
    property url source
    // Pas na het eerste echte beeld infaden, anders flitst er een lege kaart.
    property bool ready: false
    readonly property bool failed: player.error !== MediaPlayer.NoError
    readonly property alias texture: frame
    // Zelfde maat als de loopjes uit backend.py make_clip.
    width: 960
    height: 540

    MediaPlayer {
        id: player
        source: root.source
        loops: MediaPlayer.Infinite
        videoOutput: output
        // Hier en niet in root.onSourceChanged: die loopt vóór deze binding.
        onSourceChanged: if (player.source.toString()) player.play()
        // Geen AudioOutput: de loopjes zijn stil (en hebben ook geen geluid).
    }
    VideoOutput {
        id: output
        width: root.width
        height: root.height
        fillMode: VideoOutput.Stretch
    }
    Connections {
        target: output.videoSink
        enabled: !root.ready
        function onVideoFrameChanged() {
            root.ready = true;
        }
    }
    ShaderEffectSource {
        id: frame
        visible: false
        sourceItem: output
        hideSource: true
        live: true
        smooth: true
    }
    Component.onCompleted: if (source.toString()) player.play()
    onSourceChanged: ready = false
}
