/*
    HAL 9000 video layer for the 2001 lock screen.

    Loaded via Loader from LockScreenUi.qml (with a small delay) so the
    QtMultimedia plugin load and first-frame decode stay off the greeter's
    window-mapping critical path — that latency was part of the startup
    "old screen flash". The video fades in over the black backdrop once
    playback reaches PlayingState.
*/
import QtQuick
import QtMultimedia

Item {
    anchors.fill: parent

    // 2001: A Space Odyssey (1968) — HAL monitoring loop. Silent (the remux
    // is video-only), loops forever. Source: BDMV STREAM/00317.m2ts remuxed
    // to 1080p h264. Needs software FFmpeg decode — the GPU runs near-full
    // from the AI stack and Qt 6.12's HW-decode paths (VDPAU/CUDA) fail or
    // abort on it; see the kscreenlocker_greet wrapper:
    // ~/Downloads/hal9000-locker-fix.sh
    MediaPlayer {
        id: halPlayer
        source: "/usr/share/sddm/themes/monochrome/hal9000.mp4"
        autoPlay: true
        loops: MediaPlayer.Infinite
        videoOutput: halVideo.videoSink
        onErrorOccurred: console.warn("hal9000.mp4 playback error: " + errorString)
    }

    VideoOutput {
        id: halVideo
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        endOfStreamPolicy: VideoOutput.KeepLastFrame
        opacity: 0
        states: State {
            name: "playing"
            when: halPlayer.playbackState === MediaPlayer.PlayingState
            PropertyChanges { target: halVideo; opacity: 1 }
        }
        transitions: Transition {
            NumberAnimation { properties: "opacity"; duration: 400 }
        }
    }
}
