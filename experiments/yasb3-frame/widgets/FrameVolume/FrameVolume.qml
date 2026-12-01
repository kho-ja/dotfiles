pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes

// Volume as a single icon for the frame bar. Hovering slides the volume panel out of the bar —
// same sheet animation as Weather, Clock, Network, etc. Device switching and per-app sliders
// all work inside the panel. Right-click on the icon toggles mute; scroll wheel adjusts level.
Item {
    id: frameVolume

    required property BarBase bar
    readonly property Theme theme: bar.theme

    property int iconSize: theme.bar.iconFont.pixelSize
    property color textColor: theme.colors.text
    property color iconTrackColor: theme.colors.textDisabled
    property color accentColor: theme.colors.accent
    property color secondaryTextColor: theme.colors.textSecondary
    property color tertiaryTextColor: theme.colors.textTertiary
    property color dividerColor: theme.colors.divider
    property color hoverColor: theme.colors.hover
    property color selectedColor: theme.colors.selected
    property color cardColor: theme.colors.card
    property color cardBorderColor: theme.colors.cardBorder
    property color secondaryBgColor: theme.colors.backgroundSecondary
    property bool beepOnRelease: true
    property bool showApps: true
    property bool appsExpanded: false
    property list<string> icons: ["\ue992", "\ue993", "\ue994", "\ue995"]
    property string mutedIcon: "\ue74f"
    property font iconFont
    iconFont.family: theme.bar.iconFont.family
    iconFont.weight: theme.bar.iconFont.weight
    iconFont.variableAxes: theme.bar.iconFont.variableAxes
    property font popupFont
    popupFont.family: theme.popup.font.family
    popupFont.pixelSize: 13
    property font popupSmallFont
    popupSmallFont.family: theme.popup.font.family
    popupSmallFont.pixelSize: 12
    property font popupTitleFont
    popupTitleFont.family: theme.popup.font.family
    popupTitleFont.pixelSize: 16
    popupTitleFont.weight: 600
    property font popupIconFont
    popupIconFont.family: theme.popup.iconFont.family
    popupIconFont.weight: theme.popup.iconFont.weight
    popupIconFont.variableAxes: theme.popup.iconFont.variableAxes

    implicitWidth: iconSize
    implicitHeight: iconSize

    AudioOutput { id: audio }

    function volumeIcon(level: int, muted: bool): string {
        if (muted) return mutedIcon
        if (level === 0 || icons.length < 2) return icons[0] ?? ""
        return icons[1 + Math.min(icons.length - 2, Math.floor(level * (icons.length - 1) / 100))]
    }

    // The sliding sheet — declared here, shown by Popout.qml on hover
    property Component popout: Component {
        ColumnLayout {
            id: volumeSheet
            spacing: 0

            // State local to the popout
            property bool devicesOpen: false
            property bool appsOpen: frameVolume.appsExpanded

            // Header: device name + expand toggle
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 8
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: audio.deviceName || "No output device"
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: frameVolume.textColor
                    font: frameVolume.popupTitleFont
                }

                // Expand/collapse devices
                Rectangle {
                    visible: audio.devices.length > 1
                    width: 24; height: 24; radius: 4
                    color: devicesArea.containsMouse ? frameVolume.hoverColor : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: volumeSheet.devicesOpen ? "\ue70e" : "\ue70d"
                        color: frameVolume.textColor
                        font.family: frameVolume.popupIconFont.family
                        font.weight: frameVolume.popupIconFont.weight
                        font.variableAxes: frameVolume.popupIconFont.variableAxes
                        font.pixelSize: 12
                    }
                    MouseArea {
                        id: devicesArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: volumeSheet.devicesOpen = !volumeSheet.devicesOpen
                    }
                }
            }

            // Device list
            Column {
                Layout.fillWidth: true
                Layout.bottomMargin: 4
                visible: volumeSheet.devicesOpen && audio.devices.length > 1
                spacing: 2

                Repeater {
                    model: audio.devices
                    delegate: Rectangle {
                        id: device
                        required property var modelData
                        width: parent.width
                        height: 34; radius: 4
                        color: modelData.current ? frameVolume.selectedColor
                            : deviceArea.containsMouse ? frameVolume.hoverColor : "transparent"

                        Text {
                            x: 10; anchors.verticalCenter: parent.verticalCenter
                            text: "\ue7f5"
                            color: frameVolume.textColor
                            opacity: device.modelData.current ? 1 : 0.75
                            font.family: frameVolume.popupIconFont.family
                            font.weight: frameVolume.popupIconFont.weight
                            font.variableAxes: frameVolume.popupIconFont.variableAxes
                            font.pixelSize: 14
                        }
                        Text {
                            x: 36; width: parent.width - 72; anchors.verticalCenter: parent.verticalCenter
                            text: device.modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight
                            color: device.modelData.current ? frameVolume.textColor : frameVolume.secondaryTextColor
                            font: frameVolume.popupFont
                        }
                        Text {
                            anchors.right: parent.right; anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            visible: device.modelData.current
                            text: "\ue73e"
                            color: frameVolume.accentColor
                            font.family: frameVolume.popupIconFont.family
                            font.weight: frameVolume.popupIconFont.weight
                            font.variableAxes: frameVolume.popupIconFont.variableAxes
                            font.pixelSize: 12
                        }
                        MouseArea {
                            id: deviceArea; anchors.fill: parent
                            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { audio.setDevice(device.modelData.id); volumeSheet.devicesOpen = false }
                        }
                    }
                }
            }

            // Divider
            Rectangle {
                Layout.fillWidth: true; Layout.bottomMargin: 10
                implicitHeight: 1; color: frameVolume.dividerColor
            }

            // Master slider row
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: frameVolume.showApps && audio.apps.length > 0 ? 8 : 0
                spacing: 4

                // Mute button (speaker icon)
                Rectangle {
                    width: 28; height: 28; radius: 4
                    color: muteArea.containsMouse ? frameVolume.hoverColor : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: frameVolume.volumeIcon(audio.volume, audio.muted)
                        color: frameVolume.textColor
                        font.family: frameVolume.iconFont.family
                        font.weight: frameVolume.iconFont.weight
                        font.variableAxes: frameVolume.iconFont.variableAxes
                        font.pixelSize: 16
                    }
                    MouseArea {
                        id: muteArea; anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: audio.toggleMute()
                    }
                }

                Slider {
                    Layout.fillWidth: true
                    from: 0; to: 100; value: audio.volume
                    enabled: audio.available
                    palette.active.accent: frameVolume.accentColor
                    palette.inactive.accent: frameVolume.accentColor
                    onMoved: audio.setVolume(Math.round(value))
                    onPressedChanged: { if (!pressed && frameVolume.beepOnRelease) audio.beep() }
                }

                Text {
                    Layout.preferredWidth: 28
                    horizontalAlignment: Text.AlignRight
                    text: audio.volume
                    color: frameVolume.textColor
                    font: frameVolume.popupFont
                }

                // Expand/collapse apps
                Rectangle {
                    visible: frameVolume.showApps && audio.apps.length > 0
                    width: 24; height: 24; radius: 4
                    color: appsToggleArea.containsMouse ? frameVolume.hoverColor : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: volumeSheet.appsOpen ? "\ue70e" : "\ue70d"
                        color: frameVolume.textColor
                        font.family: frameVolume.popupIconFont.family
                        font.weight: frameVolume.popupIconFont.weight
                        font.variableAxes: frameVolume.popupIconFont.variableAxes
                        font.pixelSize: 12
                    }
                    MouseArea {
                        id: appsToggleArea; anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: volumeSheet.appsOpen = !volumeSheet.appsOpen
                    }
                }
            }

            // Per-app volumes
            Rectangle {
                Layout.fillWidth: true; Layout.bottomMargin: 10
                visible: volumeSheet.appsOpen && frameVolume.showApps && audio.apps.length > 0
                implicitHeight: appList.implicitHeight + 12
                radius: 8
                color: frameVolume.cardColor
                border.width: 1; border.color: frameVolume.cardBorderColor

                Column {
                    id: appList
                    x: 8; y: 6; width: parent.width - 22

                    Repeater {
                        model: audio.apps
                        delegate: RowLayout {
                            id: app
                            required property var modelData
                            width: appList.width; spacing: 8

                            Rectangle {
                                Layout.preferredWidth: 36; Layout.preferredHeight: 36
                                radius: 6
                                color: appIconArea.containsMouse ? frameVolume.hoverColor : "transparent"
                                Image {
                                    anchors.centerIn: parent; width: 20; height: 20
                                    source: app.modelData.icon; sourceSize: Qt.size(40, 40)
                                    opacity: app.modelData.muted ? 0.5 : 1
                                }
                                MouseArea {
                                    id: appIconArea; anchors.fill: parent
                                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: audio.setAppMuted(app.modelData.key, !app.modelData.muted)
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 0
                                RowLayout {
                                    Layout.fillWidth: true; Layout.topMargin: 6
                                    Text {
                                        Layout.fillWidth: true
                                        text: app.modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight
                                        color: app.modelData.muted ? frameVolume.tertiaryTextColor : frameVolume.secondaryTextColor
                                        font: frameVolume.popupSmallFont
                                    }
                                    Text {
                                        text: app.modelData.muted ? "Muted" : Math.round(appSlider.value)
                                        color: frameVolume.tertiaryTextColor
                                        font: frameVolume.popupSmallFont
                                    }
                                }
                                Slider {
                                    id: appSlider
                                    Layout.fillWidth: true
                                    Layout.leftMargin: -(leftPadding + handle.width / 2)
                                    Layout.rightMargin: -(rightPadding + handle.width / 2)
                                    from: 0; to: 100; value: app.modelData.volume
                                    opacity: app.modelData.muted ? 0.5 : 1
                                    palette.active.accent: frameVolume.accentColor
                                    palette.inactive.accent: frameVolume.accentColor
                                    onMoved: audio.setAppVolume(app.modelData.key, Math.round(value))
                                    onPressedChanged: { if (!pressed && frameVolume.beepOnRelease) audio.beep() }
                                }
                            }
                        }
                    }
                }
            }

            // Footer: Sound settings link
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36; radius: 6
                color: soundSettingsArea.containsMouse ? frameVolume.hoverColor : "transparent"
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                    Text {
                        Layout.fillWidth: true
                        text: "Sound settings"
                        color: soundSettingsArea.containsMouse ? frameVolume.textColor : frameVolume.secondaryTextColor
                        font: frameVolume.popupSmallFont
                    }
                    Text {
                        text: "\ue76c"
                        color: frameVolume.textColor
                        opacity: soundSettingsArea.containsMouse ? 1 : 0.75
                        font.family: frameVolume.popupIconFont.family
                        font.weight: frameVolume.popupIconFont.weight
                        font.variableAxes: frameVolume.popupIconFont.variableAxes
                        font.pixelSize: 10
                    }
                }
                MouseArea {
                    id: soundSettingsArea; anchors.fill: parent
                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: Qt.openUrlExternally("ms-settings:sound")
                }
            }
        }
    }

    // Bar icon — speaker glyph, faint full-volume track behind it
    Item {
        anchors.centerIn: parent
        implicitWidth: iconText.implicitWidth
        implicitHeight: iconText.implicitHeight

        Text {
            visible: !audio.muted
            text: frameVolume.icons[frameVolume.icons.length - 1] ?? ""
            color: frameVolume.iconTrackColor
            font.family: frameVolume.iconFont.family
            font.weight: frameVolume.iconFont.weight
            font.variableAxes: frameVolume.iconFont.variableAxes
            font.pixelSize: frameVolume.iconSize
        }

        Text {
            id: iconText
            text: frameVolume.volumeIcon(audio.volume, audio.muted)
            color: frameVolume.textColor
            font.family: frameVolume.iconFont.family
            font.weight: frameVolume.iconFont.weight
            font.variableAxes: frameVolume.iconFont.variableAxes
            font.pixelSize: frameVolume.iconSize
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: audio.toggleMute()
        onWheel: wheel => {
            if (!audio.available) return
            const delta = wheel.angleDelta.y || wheel.angleDelta.x
            if (delta !== 0)
                audio.setVolume(Math.max(0, Math.min(100, audio.volume + (delta > 0 ? 2 : -2))))
        }
    }
}
