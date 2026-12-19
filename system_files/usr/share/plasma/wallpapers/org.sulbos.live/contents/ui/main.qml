// SulbOS Live wallpaper (D-037): the SulbOS gradient as a slow, seamless video loop.
// It saves power: it plays only on mains power (unless the user allows battery), and pauses
// while a maximized or full screen window covers it. If anything is unknown or the video
// cannot play, it shows the still SulbOS wallpaper. No sound, no network.
import QtQuick
import QtMultimedia
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.taskmanager as TaskManager

WallpaperItem {
    id: root

    readonly property bool dark: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Dark
    readonly property url still: Qt.resolvedUrl("file:///usr/share/wallpapers/SulbOS/contents/" + (dark ? "images_dark" : "images") + "/3840x2160.jpg")
    readonly property url clip: Qt.resolvedUrl("../videos/" + (dark ? "sulbos-dark.webm" : "sulbos-light.webm"))

    // Power: play only when the power engine says mains power is plugged in.
    property bool onMains: false
    P5Support.DataSource {
        engine: "powermanagement"
        connectedSources: ["AC Adapter"]
        onDataChanged: root.onMains = data["AC Adapter"] ? data["AC Adapter"]["Plugged in"] === true : false
    }

    // Covered: any maximized or full screen window on the current desktop (any screen).
    TaskManager.VirtualDesktopInfo { id: desktops }
    TaskManager.ActivityInfo { id: activities }
    TaskManager.TasksModel {
        id: tasks
        virtualDesktop: desktops.currentDesktop
        activity: activities.currentActivity
        filterByCurrentVirtualDesktop: true
        filterByActivity: true
        filterByScreen: false
        filterMinimized: true
        groupMode: TaskManager.TasksModel.GroupDisabled
    }
    property int coveringWindows: 0
    Instantiator {
        model: tasks
        delegate: QtObject {
            required property bool IsMaximized
            required property bool IsFullScreen
            readonly property bool covers: IsMaximized || IsFullScreen
            onCoversChanged: root.coveringWindows += covers ? 1 : -1
            Component.onCompleted: if (covers) root.coveringWindows += 1
            Component.onDestruction: if (covers) root.coveringWindows -= 1
        }
    }

    readonly property bool shouldPlay: (onMains || root.configuration.PlayOnBattery)
        && !(root.configuration.PauseWhenCovered && coveringWindows > 0)
        && video.error === MediaPlayer.NoError

    accentColor: dark ? "#3a6fd8" : "#5b8ff0"

    Image {
        anchors.fill: parent
        source: root.still
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: root.width
        sourceSize.height: root.height
    }

    Video {
        id: video
        anchors.fill: parent
        source: root.clip
        fillMode: VideoOutput.PreserveAspectCrop
        loops: MediaPlayer.Infinite
        muted: true
        // Shown only once a frame is ready, so a failure leaves the still picture.
        visible: video.hasVideo && video.error === MediaPlayer.NoError
    }

    onShouldPlayChanged: shouldPlay ? video.play() : video.pause()
    Component.onCompleted: {
        // Show the first frame even when paused, then play if allowed.
        video.play();
        if (!shouldPlay) {
            video.pause();
        }
    }
}
