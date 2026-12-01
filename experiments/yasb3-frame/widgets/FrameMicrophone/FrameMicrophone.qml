pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes

// Microphone as a single icon for the frame bar. Hovering slides the microphone panel out of the
// bar — same sheet animation as Weather, Clock, Network, etc. Device switching works inside the
// panel. Right-click on the icon toggles mute; scroll wheel adjusts level.
Item {
    id: frameMicrophone

    required property BarBase bar
    readonly property Theme theme: bar.theme

    property int iconSize: theme.bar.iconFont.pixelSize
    property color textColor: theme.colors.text
    property color accentColor: theme.colors.accent
    property color secondaryTextColor: theme.colors.textSecondary
    property color dividerColor: theme.colors.divider
    property color hoverColor: theme.colors.hover
    property color selectedColor: theme.colors.selected
    property color secondaryBgColor: theme.colors.backgroundSecondary
    property string icon: "\ue720"
    property string mutedIcon: "\uf781"
    property font iconFont
    iconFont.family: theme.bar.iconFont.family
    iconFont.weight: theme.bar.iconFont.weight
    iconFont.variableAxes: theme.bar.iconFont.variableAxes
    property font popupFont
    popupFont.family: theme.popup.font.family
    popupFont.pixelSize: 13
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

    AudioInput { id: audio }

    readonly property string currentIcon: audio.available && !audio.muted ? icon : mutedIcon

    // The sliding sheet — declared here, shown by Popout.qml on hover
    property Component popout: Component {
        ColumnLayout {
            id: micSheet
            spacing: 0

            property bool devicesOpen: false

            // Header: device name + expand toggle
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 8
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: audio.deviceName || "No microphone"
                    textFormat: Text.PlainText; elide: Text.ElideRight
                    color: frameMicrophone.textColor
                    font: frameMicrophone.popupTitleFont
                }

                Rectangle {
                    visible: audio.devices.length > 1
                    width: 24; height: 24; radius: 4
                    color: devicesToggleArea.containsMouse ? frameMicrophone.hoverColor : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: micSheet.devicesOpen ? "\ue70e" : "\ue70d"
                        color: frameMicrophone.textColor
                        font.family: frameMicrophone.popupIconFont.family
                        font.weight: frameMicrophone.popupIconFont.weight
                        font.variableAxes: frameMicrophone.popupIconFont.variableAxes
                        font.pixelSize: 12
                    }
                    MouseArea {
                        id: devicesToggleArea; anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: micSheet.devicesOpen = !micSheet.devicesOpen
                    }
                }
            }

            // Device list
            Column {
                Layout.fillWidth: true
                Layout.bottomMargin: 4
                visible: micSheet.devicesOpen && audio.devices.length > 1
                spacing: 2

                Repeater {
                    model: audio.devices
                    delegate: Rectangle {
                        id: device
                        required property var modelData
                        width: parent.width; height: 34; radius: 4
                        color: modelData.current ? frameMicrophone.selectedColor
                            : deviceArea.containsMouse ? frameMicrophone.hoverColor : "transparent"

                        Text {
                            x: 10; anchors.verticalCenter: parent.verticalCenter
                            text: "\ue720"
                            color: frameMicrophone.textColor
                            opacity: device.modelData.current ? 1 : 0.75
                            font.family: frameMicrophone.popupIconFont.family
                            font.weight: frameMicrophone.popupIconFont.weight
                            font.variableAxes: frameMicrophone.popupIconFont.variableAxes
                            font.pixelSize: 14
                        }
                        Text {
                            x: 36; width: parent.width - 72; anchors.verticalCenter: parent.verticalCenter
                            text: device.modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight
                            color: device.modelData.current ? frameMicrophone.textColor : frameMicrophone.secondaryTextColor
                            font: frameMicrophone.popupFont
                        }
                        Text {
                            anchors.right: parent.right; anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            visible: device.modelData.current
                            text: "\ue73e"
                            color: frameMicrophone.accentColor
                            font.family: frameMicrophone.popupIconFont.family
                            font.weight: frameMicrophone.popupIconFont.weight
                            font.variableAxes: frameMicrophone.popupIconFont.variableAxes
                            font.pixelSize: 12
                        }
                        MouseArea {
                            id: deviceArea; anchors.fill: parent
                            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { audio.setDevice(device.modelData.id); micSheet.devicesOpen = false }
                        }
                    }
                }
            }

            // Divider
            Rectangle {
                Layout.fillWidth: true; Layout.bottomMargin: 10
                implicitHeight: 1; color: frameMicrophone.dividerColor
            }

            // Level slider row
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 8
                spacing: 4

                // Mute button
                Rectangle {
                    width: 28; height: 28; radius: 4
                    color: muteArea.containsMouse ? frameMicrophone.hoverColor : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: frameMicrophone.currentIcon
                        color: frameMicrophone.textColor
                        font.family: frameMicrophone.iconFont.family
                        font.weight: frameMicrophone.iconFont.weight
                        font.variableAxes: frameMicrophone.iconFont.variableAxes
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
                    palette.active.accent: frameMicrophone.accentColor
                    palette.inactive.accent: frameMicrophone.accentColor
                    onMoved: audio.setVolume(Math.round(value))
                }

                Text {
                    Layout.preferredWidth: 28
                    horizontalAlignment: Text.AlignRight
                    text: audio.volume
                    color: frameMicrophone.textColor
                    font: frameMicrophone.popupFont
                }
            }

            // Footer: Sound settings link
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36; radius: 6
                color: soundSettingsArea.containsMouse ? frameMicrophone.hoverColor : "transparent"
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                    Text {
                        Layout.fillWidth: true
                        text: "Sound settings"
                        color: soundSettingsArea.containsMouse ? frameMicrophone.textColor : frameMicrophone.secondaryTextColor
                        font: frameMicrophone.popupFont
                    }
                    Text {
                        text: "\ue76c"
                        color: frameMicrophone.textColor
                        opacity: soundSettingsArea.containsMouse ? 1 : 0.75
                        font.family: frameMicrophone.popupIconFont.family
                        font.weight: frameMicrophone.popupIconFont.weight
                        font.variableAxes: frameMicrophone.popupIconFont.variableAxes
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

    // Bar icon
    Text {
        anchors.centerIn: parent
        text: frameMicrophone.currentIcon
        color: frameMicrophone.textColor
        font.family: frameMicrophone.iconFont.family
        font.weight: frameMicrophone.iconFont.weight
        font.variableAxes: frameMicrophone.iconFont.variableAxes
        font.pixelSize: frameMicrophone.iconSize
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
