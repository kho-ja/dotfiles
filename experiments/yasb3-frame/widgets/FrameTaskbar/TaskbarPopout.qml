pragma ComponentBehavior: Bound

import QtQuick
import Yasb

// Live window thumbnails hosted by the frame's shared Popout.qml window.
Item {
    id: preview

    required property TaskbarApps backend
    required property var barWindow
    required property var button
    required property bool peek
    required property int previewWidth
    required property color tint
    required property color textColor
    required property color secondaryTextColor
    required property color hoverColor
    required property color pressedColor
    required property real radius
    required property font titleFont
    required property font iconFont
    required property string closeIcon
    required property color closeColor
    required property color closeTextColor
    required property color attentionColor

    readonly property var windows: button?.windows ?? []
    readonly property int cardWidth: previewWidth
    readonly property int thumbHeight: Math.round(cardWidth * 9 / 16)
    readonly property int cardHeight: thumbHeight + 42
    readonly property int columns: Math.max(1, Math.min(windows.length, 2))
    readonly property int rows: windows.length === 0 ? 0 : Math.ceil(windows.length / columns)

    implicitWidth: windows.length === 0 ? 0 : columns * (cardWidth + 4) + 12
    implicitHeight: windows.length === 0 ? 0 : rows * (cardHeight + 4) + 12

    Rectangle {
        anchors.fill: parent
        radius: preview.radius
        color: preview.tint
    }

    Grid {
        anchors.fill: parent
        anchors.margins: 6
        columns: preview.columns
        rowSpacing: 4
        columnSpacing: 4

        Repeater {
            model: preview.windows

            delegate: Item {
                id: card

                required property var modelData
                width: preview.cardWidth
                height: preview.cardHeight
                Accessible.role: Accessible.Button
                Accessible.name: modelData?.title ?? ""

                Rectangle {
                    anchors.fill: parent
                    radius: 6
                    color: card.modelData?.flashing ? Qt.alpha(preview.attentionColor, 0.28)
                        : cardTap.pressed ? preview.pressedColor : cardHover.hovered ? preview.hoverColor : "transparent"
                }

                Image {
                    x: 6
                    y: 9
                    source: card.modelData?.icon ?? ""
                    width: 16
                    height: 16
                    sourceSize: Qt.size(16, 16)
                }

                Text {
                    x: 30
                    width: card.width - 64
                    height: 34
                    verticalAlignment: Text.AlignVCenter
                    text: card.modelData?.title ?? ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Qt.alpha(preview.textColor, 0.9)
                    font: preview.titleFont
                }

                Rectangle {
                    id: closeButton

                    readonly property bool hovered: cardHover.hovered
                        && contains(mapFromItem(card, cardHover.point.position))
                    x: card.width - 28
                    y: 6
                    width: 22
                    height: 22
                    radius: 4
                    visible: cardHover.hovered
                    color: hovered ? preview.closeColor : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: preview.closeIcon
                        color: closeButton.hovered ? preview.closeTextColor : preview.secondaryTextColor
                        font: preview.iconFont
                    }
                }

                Item {
                    x: 6
                    y: 34
                    width: card.width - 12
                    height: preview.thumbHeight

                    WindowThumbnail {
                        readonly property real aspect: sourceWidth > 0 && sourceHeight > 0
                            ? sourceWidth / sourceHeight : parent.width / parent.height
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height * aspect)
                        height: width / aspect
                        hwnd: card.modelData?.hwnd ?? 0
                    }
                }

                HoverHandler {
                    id: cardHover

                    onHoveredChanged: {
                        if (preview.peek && preview.backend.peekAvailable)
                            preview.backend.peek(hovered ? card.modelData.hwnd : 0,
                                [preview.Window.window, preview.barWindow])
                    }
                }

                TapHandler {
                    id: cardTap

                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onTapped: (point, mouseButton) => {
                        if (mouseButton === Qt.MiddleButton || closeButton.hovered)
                            preview.backend.close(card.modelData.hwnd)
                        else
                            preview.backend.focus(card.modelData.hwnd)
                    }
                }
            }
        }
    }
}
