pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes

// Now playing in the bar: the album art in a circle beside the title. The player's art, timeline and transport
// controls, and the playing app's volume, show in the bar's shared panel.
Item {
    id: media

    component PopupIcons: QtObject {
        property string volume
        property string muted
        property string app
        property string cover
        property string shuffle
        property string previous
        property string play
        property string pause
        property string next
        property string repeat
        property string repeatOne
    }

    component Settings: QtObject {
        required property Theme theme

        // Shown even when nothing is playing, as the icon glyph
        property bool hideEmpty: false
        // The album art on the bar, in a circle; the icon glyph, in iconFont, shows while there is none
        property bool showThumbnail: true
        property int thumbnailSize: 20
        property string icon: "\ue8d6"
        property int iconSize: theme.bar.iconFont.pixelSize
        property bool showArtist: false
        property bool showProgress: false
        // The title's widest size on the bar, in pixels
        property int maxLabelWidth: 150
        property int popupWidth: 280
        // The album art in the popup and its rounded corners
        property int imageSize: 160
        property int imageRadius: 12
        // How dim the album art blurred behind the popup's content is, 0 to 1; 1 hides it
        property real artworkDim: 0.85
        // Shuffle and repeat while they are on
        property color activeColor: theme.dark ? "#05ec4a" : "#0a8a3a"
        // Text on the bar takes the theme's colour, and labels the bar's font; parts set in font replace the bar's
        property color textColor: theme.colors.text
        property font font
        // Glyphs take the theme's icon font, each part unless the widget file sets it
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        // The glyph on the play button
        property color primaryGlyphColor: theme.colors.textOnAccent
        // The popup: the theme's, unless set here
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property real popupRadius: theme.popup.radius
        // Text in the popup: the theme's font family, in this widget's sizes
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property color popupDividerColor: theme.colors.divider
        readonly property PopupIcons popupIcons: PopupIcons {
            volume: "\ue767"
            muted: "\ue74f"
            // The player app's while it has no icon, and the album art's while there is none
            app: "\ue8d6"
            cover: "\ue8d6"
            shuffle: "\ue8b1"
            previous: "\uf8ac"
            play: "\uf5b0"
            pause: "\uf8ae"
            next: "\uf8ad"
            repeat: "\ue8ee"
            repeatOne: "\ue8ed"
        }
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        // Glyphs: the play button's, the other buttons', the player app's when it has no icon, and the one shown
        // without a cover
        property int playIconSize: 20
        property int controlIconSize: 16
        property int appIconSize: 16
        property int coverIconSize: 40
        // The track's title and artist, and the times beside the timeline
        property font trackTitleFont
        trackTitleFont.family: theme.popup.font.family
        trackTitleFont.pixelSize: 15
        trackTitleFont.weight: 600
        property font artistFont
        artistFont.family: theme.popup.font.family
        artistFont.pixelSize: 12
        artistFont.weight: 600
        property font timeFont
        timeFont.family: theme.popup.font.family
        timeFont.pixelSize: 11
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupHoverColor: theme.colors.hover
        property color accentColor: theme.colors.accent
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: media.theme
    }

    readonly property string label: player.title && media.settings.showArtist && player.artist
        ? `${player.title} - ${player.artist}` : player.title || player.appName
    readonly property var app: audio.apps.find(entry => (player.appId !== "" && entry.appId === player.appId)
        || (player.process !== "" && entry.process.toLowerCase() === player.process.toLowerCase())) ?? null

    function time(seconds: real): string {
        const total = Math.max(0, Math.floor(seconds))
        const pad = value => String(value).padStart(2, "0")
        const hours = Math.floor(total / 3600)
        const minutes = Math.floor(total % 3600 / 60)
        return hours > 0 ? `${hours}:${pad(minutes)}:${pad(total % 60)}` : `${minutes}:${pad(total % 60)}`
    }

    readonly property bool shown: !settings.hideEmpty || player.available

    implicitWidth: shown ? row.implicitWidth : 0
    implicitHeight: shown ? row.implicitHeight : 0
    visible: shown
    Accessible.role: Accessible.Button
    Accessible.name: player.available ? `${player.appName}: ${player.title}` : "Nothing playing"

    NowPlaying {
        id: player
        positionInterval: 1000
    }

    AudioOutput { id: audio }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        // A wheel over the widget moves through this app's sessions
        onWheel: wheel => {
            const delta = wheel.angleDelta.y || wheel.angleDelta.x
            if (delta !== 0)
                player.switchSession(delta > 0 ? -1 : 1)
        }
    }

    Row {
        id: row
        // Centred in the bar's slot, which is wider than the row on a vertical bar
        x: (parent.width - width) / 2
        height: parent.height
        spacing: 6

        Item {
            id: cover
            y: Math.round((parent.height - height) / 2)
            width: media.settings.thumbnailSize
            height: media.settings.thumbnailSize
            visible: media.settings.showThumbnail && thumbnail.status === Image.Ready
            layer.enabled: visible
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: coverCircle
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }

            Image {
                id: thumbnail
                anchors.fill: parent
                source: player.thumbnail
                sourceSize: Qt.size(media.settings.thumbnailSize * 2, media.settings.thumbnailSize * 2)
                fillMode: Image.PreserveAspectCrop
            }

            Rectangle {
                id: coverCircle
                anchors.fill: parent
                radius: width / 2
                visible: false
                layer.enabled: true
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: !cover.visible
            text: media.settings.icon
            color: media.settings.textColor
            font.family: media.settings.iconFont.family
            font.weight: media.settings.iconFont.weight
            font.variableAxes: media.settings.iconFont.variableAxes
            font.pixelSize: media.settings.iconSize
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            // No room for a title on a vertical bar; the full title shows in the popout
            visible: player.available && !media.bar.vertical
            width: Math.min(implicitWidth, media.settings.maxLabelWidth)
            text: media.label
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: media.settings.textColor
            font: media.settings.font
        }
    }

    // The progress line: along the bar's bottom edge, or its inner (screen-facing) edge on a vertical bar
    Rectangle {
        x: media.bar.vertical ? parent.width - width : 0
        y: media.bar.vertical ? 0 : parent.height - height
        width: media.bar.vertical ? 2 : parent.width * (player.duration > 0 ? Math.min(1, player.position / player.duration) : 0)
        height: media.bar.vertical ? parent.height * (player.duration > 0 ? Math.min(1, player.position / player.duration) : 0) : 2
        radius: 1
        visible: media.settings.showProgress && player.duration > 0
        color: media.settings.accentColor
    }

    component PlayerButton: Item {
        id: button

        property string glyph
        property bool active: false
        property bool primary: false

        signal clicked

        width: 40
        height: 40
        opacity: area.pressed ? 0.5 : 1
        Accessible.role: Accessible.Button
        Accessible.onPressAction: button.clicked()

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: button.primary && button.enabled ? media.settings.popupTextColor : area.containsMouse ? media.settings.popupHoverColor : "transparent"
        }

        Text {
            anchors.centerIn: parent
            text: button.glyph
            font.family: media.settings.popupIconFont.family
            font.weight: media.settings.popupIconFont.weight
            font.variableAxes: media.settings.popupIconFont.variableAxes
            font.pixelSize: button.primary ? media.settings.playIconSize : media.settings.controlIconSize
            color: button.primary && button.enabled ? media.settings.primaryGlyphColor
                : button.active ? media.settings.activeColor : media.settings.popupTextColor
            opacity: button.enabled ? 1 : 0.35
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    property Component popout: Component {
        // Popout.qml sizes the panel from the root's implicitWidth/implicitHeight, so the root is an Item that
        // reports them and gives its content a real rectangle to fill
        Item {
            implicitWidth: media.settings.popupWidth
            implicitHeight: popupContent.implicitHeight + 2

            width: implicitWidth
            height: implicitHeight

            // No background of its own: the shared panel draws the sheet; only the album art blurred behind
            // the content is added here

            // The album art blurred behind the content
            Item {
                anchors.fill: parent
                anchors.margins: 1
                visible: media.settings.artworkDim < 1 && player.thumbnail !== ""
                opacity: 1 - media.settings.artworkDim
                layer.enabled: visible
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: artworkMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                }

                Image {
                    anchors.fill: parent
                    anchors.margins: -48
                    source: player.thumbnail
                    sourceSize: Qt.size(96, 96)
                    fillMode: Image.PreserveAspectCrop
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        blurEnabled: true
                        blur: 1
                        blurMax: 48
                    }
                }

                Rectangle {
                    id: artworkMask
                    anchors.fill: parent
                    radius: media.settings.popupRadius - 1
                    visible: false
                    layer.enabled: true
                }
            }

            ColumnLayout {
                id: popupContent
                anchors.fill: parent
                spacing: 0

                Item {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.topMargin: 12
                    implicitHeight: 24
                    z: 1

                    Item {
                        id: volumeIcon
                        width: 24
                        height: 24
                        Accessible.role: Accessible.Button
                        Accessible.name: media.app?.muted ? `Unmute ${player.appName}` : `Mute ${player.appName}`
                        Accessible.onPressAction: {
                            if (media.app)
                                audio.setAppMuted(media.app.key, !media.app.muted)
                        }

                        Text {
                            anchors.centerIn: parent
                            text: media.app?.muted ? media.settings.popupIcons.muted : media.settings.popupIcons.volume
                            color: media.settings.popupTextColor
                            font.family: media.settings.popupIconFont.family
                            font.weight: media.settings.popupIconFont.weight
                            font.variableAxes: media.settings.popupIconFont.variableAxes
                            font.pixelSize: media.settings.controlIconSize
                            opacity: !media.app ? 0.3 : media.app.muted ? 0.6 : 1
                        }

                        MouseArea {
                            id: volumeArea
                            anchors.fill: parent
                            enabled: media.app !== null
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: audio.setAppMuted(media.app.key, !media.app.muted)
                            onWheel: wheel => {
                                const delta = wheel.angleDelta.y || wheel.angleDelta.x
                                if (delta !== 0)
                                    audio.setAppVolume(media.app.key, Math.max(0, Math.min(100, media.app.volume + (delta > 0 ? 5 : -5))))
                            }
                        }
                    }

                    Rectangle {
                        x: (volumeIcon.width - width) / 2
                        y: volumeIcon.height
                        width: 32
                        height: 144
                        radius: 10
                        visible: volumeArea.containsMouse || volumeBoxHover.hovered
                        color: media.settings.popupColor
                        border.width: 1
                        border.color: media.settings.popupBorderColor

                        HoverHandler {
                            id: volumeBoxHover
                        }

                        Slider {
                            id: volumeSlider
                            anchors.fill: parent
                            topPadding: 12
                            bottomPadding: 12
                            leftPadding: 8
                            rightPadding: 8
                            orientation: Qt.Vertical
                            from: 0
                            to: 100
                            wheelEnabled: true
                            value: media.app?.volume ?? 0
                            onMoved: audio.setAppVolume(media.app.key, Math.round(value))
                            Accessible.name: `${player.appName} volume`
                            background: Rectangle {
                                x: volumeSlider.leftPadding + (volumeSlider.availableWidth - width) / 2
                                y: volumeSlider.topPadding
                                width: 3
                                height: volumeSlider.availableHeight
                                radius: 2
                                color: Qt.alpha(media.settings.popupTextColor, 0.1)

                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: volumeSlider.position * parent.height
                                    radius: 2
                                    color: media.settings.popupTextColor
                                }
                            }
                            handle: Item {}
                        }
                    }

                    Item {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16
                        height: 16
                        ToolTip.visible: sourceArea.containsMouse && player.appName !== ""
                        ToolTip.delay: 500
                        ToolTip.text: player.appName

                        Image {
                            id: appIcon
                            anchors.fill: parent
                            source: media.app?.icon ?? ""
                            sourceSize: Qt.size(32, 32)
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: appIcon.status !== Image.Ready
                            text: media.settings.popupIcons.app
                            color: media.settings.popupTextColor
                            font.family: media.settings.popupIconFont.family
                            font.weight: media.settings.popupIconFont.weight
                            font.variableAxes: media.settings.popupIconFont.variableAxes
                            font.pixelSize: media.settings.appIconSize
                            opacity: 0.65
                        }

                        MouseArea {
                            id: sourceArea
                            anchors.fill: parent
                            enabled: player.available
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: player.openApp()
                        }
                    }
                }
                // The header's bottom line
                Rectangle {
                    Layout.fillWidth: true
                    Layout.topMargin: 10
                    Layout.bottomMargin: 8
                    implicitHeight: 1
                    color: media.settings.popupDividerColor
                }

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: media.settings.imageSize
                    Layout.preferredHeight: media.settings.imageSize
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: coverMask
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1
                    }

                    Rectangle {
                        anchors.fill: parent
                        visible: art.status !== Image.Ready
                        color: Qt.alpha(media.settings.popupTextColor, 0.06)

                        Text {
                            anchors.centerIn: parent
                            text: media.settings.popupIcons.cover
                            color: media.settings.popupTextColor
                            font.family: media.settings.popupIconFont.family
                            font.weight: media.settings.popupIconFont.weight
                            font.variableAxes: media.settings.popupIconFont.variableAxes
                            font.pixelSize: media.settings.coverIconSize
                            opacity: 0.5
                        }
                    }

                    Image {
                        id: art
                        anchors.fill: parent
                        source: player.thumbnail
                        sourceSize: Qt.size(media.settings.imageSize * 2, media.settings.imageSize * 2)
                        fillMode: Image.PreserveAspectCrop
                    }

                    Rectangle {
                        id: coverMask
                        anchors.fill: parent
                        radius: media.settings.imageRadius
                        visible: false
                        layer.enabled: true
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: player.available
                        cursorShape: Qt.PointingHandCursor
                        onClicked: player.openApp()
                    }
                }

                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 32
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    horizontalAlignment: Text.AlignHCenter
                    text: player.available ? player.title || "Unknown Title" : "Nothing playing"
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: media.settings.popupTextColor
                    font: media.settings.trackTitleFont
                }

                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    horizontalAlignment: Text.AlignHCenter
                    text: player.available ? player.artist || "Unknown Artist" : ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: media.settings.popupSecondaryTextColor
                    font: media.settings.artistFont
                }

                Slider {
                    id: timeline
                    Layout.fillWidth: true
                    Layout.topMargin: 18
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    implicitHeight: 10
                    padding: 0
                    from: 0
                    to: Math.max(player.duration, 1)
                    enabled: player.canSeek && player.duration > 0
                    onPressedChanged: {
                        if (!pressed)
                            player.seek(value)
                    }
                    Accessible.name: "Position"
                    background: Rectangle {
                        readonly property bool thick: timeline.hovered || timeline.pressed

                        y: (timeline.height - height) / 2
                        width: timeline.width
                        height: thick ? 6 : 2
                        radius: 3
                        color: Qt.alpha(media.settings.popupTextColor, thick ? 0.2 : 0.1)

                        Rectangle {
                            width: timeline.position * parent.width
                            height: parent.height
                            radius: 3
                            color: media.settings.popupTextColor
                        }
                    }
                    handle: Item {}
                }
                Binding {
                    target: timeline
                    property: "value"
                    value: player.position
                    when: !timeline.pressed
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16

                    Text {
                        text: media.time(player.duration > 0 ? Math.min(timeline.pressed ? timeline.value : player.position, player.duration) : 0)
                        color: media.settings.popupTertiaryTextColor
                        font: media.settings.timeFont
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    Text {
                        text: media.time(player.duration)
                        color: media.settings.popupTertiaryTextColor
                        font: media.settings.timeFont
                    }
                }

                Row {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 4
                    Layout.bottomMargin: 36
                    spacing: 4

                    PlayerButton {
                        glyph: media.settings.popupIcons.shuffle
                        enabled: player.canShuffle
                        active: player.shuffle
                        onClicked: player.toggleShuffle()
                        Accessible.name: player.shuffle ? "Shuffle on" : "Shuffle"
                    }
                    PlayerButton {
                        glyph: media.settings.popupIcons.previous
                        enabled: player.canPrevious
                        onClicked: player.previous()
                        Accessible.name: "Previous"
                    }
                    PlayerButton {
                        primary: true
                        glyph: player.playing ? media.settings.popupIcons.pause : media.settings.popupIcons.play
                        enabled: player.canPlayPause
                        onClicked: player.playPause()
                        Accessible.name: player.playing ? "Pause" : "Play"
                    }
                    PlayerButton {
                        glyph: media.settings.popupIcons.next
                        enabled: player.canNext
                        onClicked: player.next()
                        Accessible.name: "Next"
                    }
                    PlayerButton {
                        glyph: player.repeat === "track" ? media.settings.popupIcons.repeatOne : media.settings.popupIcons.repeat
                        enabled: player.canRepeat
                        active: player.repeat !== "none"
                        onClicked: player.cycleRepeat()
                        Accessible.name: `Repeat: ${player.repeat}`
                    }
                }
            }
        }
    }
}
