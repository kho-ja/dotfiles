pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Themes

// The pomodoro timer as a frame widget: a small ring (or break glyph) on the left bar, the timer's
// ring, controls and today's stats in the bar's shared panel. The timer state carries on through
// restarts in %LOCALAPPDATA%\YASB\amnweb.pomodoro.json, like the amnweb.pomodoro widget's.
Item {
    id: pomodoro

    component Icons: QtObject {
        // On the bar during a break, in place of the ring
        property string breakTime
        property string reset
        property string skip
    }

    component Settings: QtObject {
        required property Theme theme

        // Minutes of each part, 1 to 180
        property int focusMinutes: 25
        property int shortBreakMinutes: 5
        property int longBreakMinutes: 15
        // Focus sessions before a long break instead of a short one
        property int sessionsBeforeLongBreak: 4
        // Whether the next part starts by itself when one ends
        property bool autoStartBreaks: true
        property bool autoStartFocus: false
        // When a part ends: a Windows toast, and a sound
        property bool toast: true
        property bool sound: true
        // A WAV file, such as Qt.resolvedUrl("ding.wav") beside this file; empty for YASB's sound
        property url soundFile
        // Hotkey that starts or pauses the timer, such as "alt+shift+p"
        property string hotkey: "alt+shift+p"
        // The ring, the break glyph and the buttons
        property color accentColor: theme.colors.accent
        property color trackColor: theme.colors.divider
        property int ringSize: 16
        property int ringThickness: 2
        // Text takes the theme's colour; parts set in font replace the bar's
        property color textColor: theme.colors.text
        property font barFont
        barFont.family: theme.bar.font.family
        barFont.pixelSize: theme.bar.font.pixelSize
        barFont.features: { "tnum": 1 }
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property Icons icons: Icons {
            breakTime: "\uec32"
            reset: "\ue72c"
            skip: "\ue893"
        }
        // The panel
        property color cardColor: theme.colors.card
        property color cardBorderColor: theme.colors.cardBorder
        property color secondaryTextColor: theme.colors.textSecondary
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 14
        popupFont.weight: 600
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
        property font timeFont
        timeFont.family: theme.popup.font.family
        timeFont.pixelSize: 34
        timeFont.weight: 600
        timeFont.features: { "tnum": 1 }
        property font valueFont
        valueFont.family: theme.popup.font.family
        valueFont.pixelSize: 20
        valueFont.weight: 600
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        property int popupIconSize: 14
    }

    component Ring: Shape {
        id: ring

        property real progress: 0
        property real thickness: 2
        property color trackColor
        property color color
        readonly property real radius: (Math.min(width, height) - thickness) / 2

        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: ring.trackColor
            strokeWidth: ring.thickness
            fillColor: "transparent"

            PathAngleArc {
                centerX: ring.width / 2
                centerY: ring.height / 2
                radiusX: ring.radius
                radiusY: ring.radius
                startAngle: 0
                sweepAngle: 360
            }
        }

        ShapePath {
            strokeColor: ring.progress > 0 ? ring.color : "transparent"
            strokeWidth: ring.thickness
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: ring.width / 2
                centerY: ring.height / 2
                radiusX: ring.radius
                radiusY: ring.radius
                startAngle: -90
                sweepAngle: 360 * Math.min(1, ring.progress)
            }
        }
    }

    component StatCard: Rectangle {
        id: card

        property string label
        property string value

        Layout.fillWidth: true
        implicitHeight: cardText.implicitHeight + 20
        radius: 8
        color: pomodoro.settings.cardColor
        border.width: 1
        border.color: pomodoro.settings.cardBorderColor

        Column {
            id: cardText

            x: 12
            y: 10
            width: parent.width - 24

            Text {
                width: parent.width
                text: card.label
                elide: Text.ElideRight
                font: pomodoro.settings.popupSmallFont
                color: pomodoro.settings.secondaryTextColor
            }

            Text {
                width: parent.width
                text: card.value
                elide: Text.ElideRight
                font: pomodoro.settings.valueFont
                color: pomodoro.settings.textColor
            }
        }
    }

    // The one timer; its state is saved with FileStore so it carries on through restarts
    component TimerState: QtObject {
        id: state

        property string phase: "focus"
        property bool running: false
        property real endsAt: 0
        // Seconds left of a paused part; -1 for a part not started
        property int remaining: -1
        property int cycle: 0
        property string day: ""
        property int sessions: 0
        property int focusSeconds: 0

        readonly property string json: JSON.stringify({ phase: state.phase, running: state.running,
            endsAt: state.endsAt, remaining: state.remaining, cycle: state.cycle, day: state.day,
            sessions: state.sessions, focusSeconds: state.focusSeconds }, null, 2)
    }

    PomodoroCore {
        id: timer
    }

    component PomodoroCore: QtObject {
        id: core

        readonly property TimerState saved: TimerState {
            onJsonChanged: Qt.callLater(core.write)
        }

        readonly property string settings: "" // unused

        property real now: Date.now()
        readonly property int duration: 60 * (saved.phase === "focus" ? pomodoro.settings.focusMinutes
            : saved.phase === "short" ? pomodoro.settings.shortBreakMinutes : pomodoro.settings.longBreakMinutes)
        readonly property int secondsLeft: saved.running ? Math.max(0, Math.ceil((saved.endsAt - now) / 1000))
            : saved.remaining < 0 ? duration : Math.min(saved.remaining, duration)
        readonly property real progress: duration > 0 ? 1 - secondsLeft / duration : 0
        readonly property bool running: saved.running
        readonly property bool started: saved.running || saved.remaining >= 0
        readonly property bool countsToday: saved.day === Qt.formatDate(new Date(now), "yyyy-MM-dd")
        readonly property int sessionsToday: countsToday ? saved.sessions : 0
        readonly property int focusSecondsToday: countsToday ? saved.focusSeconds : 0

        // A part ended; each widget shows it on its own
        signal ended(string phase, string next)

        readonly property string file: "%LOCALAPPDATA%\\YASB\\amnweb.pomodoro.json"

        Component.onCompleted: {
            const raw = FileStore.read(file)
            if (raw.trim() === "")
                return
            const state = JSON.parse(raw)
            for (const key of ["phase", "running", "endsAt", "remaining", "cycle", "day", "sessions", "focusSeconds"])
                saved[key] = state[key]
        }

        property Timer ticker: Timer {
            interval: 1000
            repeat: true
            running: core.running
            triggeredOnStart: true
            onTriggered: {
                core.now = Date.now()
                if (core.now >= core.saved.endsAt)
                    core.finish(core.now - core.saved.endsAt < 60000)
            }
        }

        function write() {
            if (!FileStore.write(file, core.saved.json))
                console.warn("Pomodoro: could not write", file)
        }

        function refresh() {
            now = Date.now()
        }

        function start() {
            now = Date.now()
            saved.endsAt = now + secondsLeft * 1000
            saved.running = true
        }

        function pause() {
            saved.remaining = secondsLeft
            saved.running = false
        }

        function toggle() {
            if (running)
                pause()
            else
                start()
        }

        function reset() {
            saved.running = false
            saved.remaining = -1
        }

        function moveTo(next: string, run: bool) {
            saved.running = false
            saved.phase = next
            saved.remaining = -1
            if (run)
                start()
        }

        function skip() {
            const run = running
            if (saved.phase === "long")
                saved.cycle = 0
            moveTo(saved.phase === "focus" ? "short" : "focus", run)
        }

        // onTime is false for a part that ended long ago, while YASB was closed, and then nothing is announced
        function finish(onTime: bool) {
            const done = saved.phase
            let next = "focus"
            if (done === "focus") {
                saved.cycle += 1
                countFocus(duration)
                next = saved.cycle >= pomodoro.settings.sessionsBeforeLongBreak ? "long" : "short"
            } else if (done === "long") {
                saved.cycle = 0
            }
            const autoStart = next === "focus" ? pomodoro.settings.autoStartFocus : pomodoro.settings.autoStartBreaks
            if (onTime)
                announce(done, next)
            moveTo(next, onTime && autoStart)
            if (onTime)
                ended(done, next)
        }

        function countFocus(seconds: int) {
            const day = Qt.formatDate(new Date(), "yyyy-MM-dd")
            if (saved.day !== day) {
                saved.day = day
                saved.sessions = 0
                saved.focusSeconds = 0
            }
            saved.sessions += 1
            saved.focusSeconds += seconds
        }

        function announce(done: string, next: string) {
            const title = done === "focus" ? "Focus done" : "Break's over"
            const message = next === "long" ? `Time for a long break, ${pomodoro.settings.longBreakMinutes} minutes`
                : next === "short" ? `Time for a short break, ${pomodoro.settings.shortBreakMinutes} minutes` : "Time to focus"
            if (pomodoro.settings.toast)
                Notifier.toast(title, message)
            if (pomodoro.settings.sound)
                Notifier.playSound(pomodoro.settings.soundFile.toString())
        }
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: pomodoro.theme
    }

    // var, not BarBase: the layout's popout panel lives on the Bar subclass
    property var layoutBar: bar

    readonly property string phaseName: timer.saved.phase === "focus" ? "Focus"
        : timer.saved.phase === "short" ? "Short break" : "Long break"
    readonly property string sessionText: timer.saved.phase === "focus"
        ? `Session ${Math.min(timer.saved.cycle + 1, settings.sessionsBeforeLongBreak)} of ${settings.sessionsBeforeLongBreak}`
        : `${Math.min(timer.saved.cycle, settings.sessionsBeforeLongBreak)} of ${settings.sessionsBeforeLongBreak} done`
    readonly property string timeText: {
        const left = timer.secondsLeft
        return `${String(Math.floor(left / 60)).padStart(2, "0")}:${String(left % 60).padStart(2, "0")}`
    }

    function focusTime(seconds: int): string {
        const minutes = Math.round(seconds / 60)
        return minutes < 60 ? `${minutes} min` : `${Math.floor(minutes / 60)} h ${minutes % 60} min`
    }

    function toggle() {
        const panel = layoutBar?.popout
        if (!panel)
            return
        if (panel.widget === pomodoro && panel.visible)
            panel.close()
        else
            panel.open(pomodoro)
    }

    // Enough for the ring or break glyph on the 48px bar
    implicitWidth: 28
    implicitHeight: 28

    Hotkey {
        keys: pomodoro.settings.hotkey
        onActivated: pomodoro.toggle()
    }

    // A part's end makes the ring pulse
    Connections {
        target: timer
        function onEnded() { pulse.restart() }
    }

    Item {
        id: marker

        anchors.centerIn: parent
        width: Math.max(pomodoro.settings.ringSize, breakGlyph.implicitWidth)
        height: pomodoro.settings.ringSize

        Ring {
            anchors.centerIn: parent
            width: pomodoro.settings.ringSize
            height: pomodoro.settings.ringSize
            visible: timer.saved.phase === "focus"
            thickness: pomodoro.settings.ringThickness
            trackColor: pomodoro.settings.trackColor
            color: pomodoro.settings.accentColor
            progress: timer.progress
        }

        Text {
            id: breakGlyph

            anchors.centerIn: parent
            visible: timer.saved.phase !== "focus"
            text: pomodoro.settings.icons.breakTime
            color: pomodoro.settings.accentColor
            font.family: pomodoro.settings.iconFont.family
            font.weight: pomodoro.settings.iconFont.weight
            font.variableAxes: pomodoro.settings.iconFont.variableAxes
            font.pixelSize: pomodoro.settings.iconSize
        }

        SequentialAnimation {
            id: pulse

            loops: 3

            NumberAnimation { target: marker; property: "scale"; to: 1.35; duration: 220; easing.type: Easing.OutCubic }
            NumberAnimation { target: marker; property: "scale"; to: 1; duration: 280; easing.type: Easing.InOutCubic }
        }
    }

    property Component popout: Component {
        Item {
            implicitWidth: 300
            // The content's height plus its 16px margins, which anchors.margins does not add
            implicitHeight: contentCol.implicitHeight + 32

            ColumnLayout {
                id: contentCol

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 16
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: "Pomodoro"
                        font: pomodoro.settings.popupTitleFont
                        color: pomodoro.settings.textColor
                    }

                    Text {
                        text: pomodoro.sessionText
                        font: pomodoro.settings.popupSmallFont
                        color: pomodoro.settings.secondaryTextColor
                    }
                }

                Text {
                    Layout.topMargin: 14
                    text: pomodoro.phaseName
                    font: pomodoro.settings.popupFont
                    color: pomodoro.settings.textColor
                }

                Item {
                    Layout.fillWidth: true
                    Layout.topMargin: 18
                    Layout.bottomMargin: 18
                    implicitHeight: 160

                    Ring {
                        anchors.centerIn: parent
                        width: 160
                        height: 160
                        thickness: 6
                        trackColor: pomodoro.settings.trackColor
                        color: pomodoro.settings.accentColor
                        progress: timer.progress
                    }

                    Column {
                        anchors.centerIn: parent

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: pomodoro.timeText
                            font: pomodoro.settings.timeFont
                            color: pomodoro.settings.textColor
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: timer.running ? "Running" : timer.started ? "Paused" : "Ready"
                            font: pomodoro.settings.popupSmallFont
                            color: pomodoro.settings.secondaryTextColor
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Button {
                        Layout.preferredWidth: 40
                        icon.width: 0
                        icon.height: 0
                        text: pomodoro.settings.icons.reset
                        font.family: pomodoro.settings.popupIconFont.family
                        font.pixelSize: pomodoro.settings.popupIconSize + 2
                        Accessible.name: "Reset"
                        onClicked: timer.reset()
                    }

                    Button {
                        Layout.fillWidth: true
                        text: timer.running ? "Pause" : timer.started ? "Resume" : "Start"
                        highlighted: true
                        onClicked: timer.toggle()
                    }

                    Button {
                        Layout.preferredWidth: 40
                        text: pomodoro.settings.icons.skip
                        font.family: pomodoro.settings.popupIconFont.family
                        font.pixelSize: pomodoro.settings.popupIconSize + 2
                        Accessible.name: "Skip to the next part"
                        onClicked: timer.skip()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 16
                    spacing: 8

                    StatCard {
                        label: "Sessions today"
                        value: String(timer.sessionsToday)
                    }

                    StatCard {
                        label: "Focus time"
                        value: pomodoro.focusTime(timer.focusSecondsToday)
                    }
                }
            }
        }
    }
}
