pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes

Item {
    id: tray

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property SystrayModel model: SystrayModel {
        screenName: tray.bar.screenName
    }
    // Native tray menus are outside the panel, so keep the shared panel alive until they close.
    readonly property bool keepPopoutOpen: model.menuOpen

    implicitWidth: 24
    implicitHeight: 24

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: toggle.containsMouse ? tray.theme.colors.hover : "transparent"

        Text {
            anchors.centerIn: parent
            text: "\ue712"
            color: tray.theme.colors.text
            font: tray.theme.bar.iconFont
        }

        MouseArea {
            id: toggle
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            Accessible.name: qsTr("System tray")
        }
    }

    property Component popout: Component {
        Rectangle {
            color: tray.theme.popup.background
            radius: tray.theme.popup.radius
            implicitWidth: 228
            implicitHeight: Math.max(48, Math.ceil(tray.model.unpinnedIcons.count / 6) * 40 + 20)

            Grid {
                anchors.fill: parent
                anchors.margins: 10
                columns: 6
                rowSpacing: 4
                columnSpacing: 4

                Repeater {
                    model: tray.model.unpinnedIcons

                    delegate: Item {
                        required property var model
                        width: 30
                        height: 30

                        Image {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            source: parent.model.source
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onClicked: mouse => tray.model.click(parent.model.iconId, mouse.button)
                            onDoubleClicked: tray.model.doubleClick(parent.model.iconId)
                            onPressAndHold: tray.model.togglePinned(parent.model.iconId)
                        }
                    }
                }
            }
        }
    }
}
