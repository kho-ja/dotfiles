pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Themes

// Your wallpapers as a grid in a panel that grows down out of a top bar, opened with a hotkey. The first card picks
// one at random, the current one is marked. It takes no room on the bar. Click a card, or use the arrows and
// Enter; Escape or the hotkey closes it.
Item {
    id: wallpapers

    required property BarBase bar
    readonly property Theme theme: bar.theme

    property string hotkey: "alt+w"
    // Folders to show; none means your Pictures folder
    property list<string> folders: ["C:/Users/saidkhuja/Pictures/Wallpapers"]
    // Transition before a wallpaper is set: circle, slide_top, diamond, split or "" for none
    property string animation: "circle"
    // Commands run after a wallpaper is set, {image} replaced by its path; matugen is not installed here
    property list<string> runAfter: []
    property int columns: 3
    property int cardWidth: 200
    property int cardHeight: 112
    property int cardRadius: 10
    property int cardSpacing: 12
    // Rows shown before the grid scrolls
    property real visibleRows: 3.6
    // The curves where the panel meets the bar, its bottom corners and the space around its contents
    property real fillet: 18
    property real cornerRadius: 24
    property real padding: 16
    property int spatialDuration: 450
    property list<real> spatialCurve: [0.38, 1.21, 0.22, 1, 1, 1]
    property int fadeDuration: 220
    property color panelColor: bar.color
    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property color placeholderColor: theme.colors.backgroundSecondary
    property color selectedColor: theme.colors.accent
    property color hoverColor: theme.colors.hover
    property font nameFont
    nameFont.family: theme.popup.font.family
    nameFont.pixelSize: 12
    property font iconFont
    iconFont.family: theme.popup.iconFont.family

    readonly property int cellWidth: cardWidth + cardSpacing
    readonly property int cellHeight: cardHeight + 30 + cardSpacing
    readonly property string screenName: bar.screenName
    property int current: -1

    implicitWidth: hoverWidth
    // A thin invisible strip in the centre of the top bar; hovering it opens the panel
    implicitHeight: 4

    // Width of the hover strip that opens the panel
    property int hoverWidth: 160

    HoverHandler {
        onHoveredChanged: {
            if (hovered) {
                closeGuard.stop()
                wallpapers.open()
            } else {
                // Closed unless the cursor reaches the panel in time
                closeGuard.restart()
            }
        }
    }

    // Closes the panel when the cursor has left both the strip and the panel
    Timer {
        id: closeGuard

        interval: 500
        onTriggered: wallpapers.close()
    }

    function toggle() {
        if (panel.visible && !exit.running)
            close();
        else
            open();
    }

    function open() {
        exit.stop();
        panel.framesUntilHidden = 0;
        library.refresh();
        panel.place();
        panel.show();
        panel.raise();
        panel.requestActivate();
        grid.forceActiveFocus();
        enter.restart();
    }

    function close() {
        if (!panel.visible || exit.running)
            return;
        enter.stop();
        exit.restart();
    }

    // Card 0 is the random pick, the wallpapers follow it. A screen index of -1 means every screen
    function pick(index: int, screen: int) {
        if (index === 0) {
            library.setRandomWallpaper()
            close()
            return
        }
        const path = library.images[index - 1]?.path ?? ""
        if (path === "")
            return
        if (screen < 0 ? library.setWallpaper(path) : library.setWallpaperOn(path, screen))
            close()
    }

    function readCurrent() {
        current = library.currentIndex(screenName);
        grid.currentIndex = current >= 0 ? current + 1 : 0;
        grid.positionViewAtIndex(grid.currentIndex, GridView.Contain);
    }

    Hotkey {
        keys: wallpapers.hotkey
        onActivated: wallpapers.toggle()
    }

    WallpaperLibrary {
        id: library

        folders: wallpapers.folders
        animation: wallpapers.animation
        onImagesChanged: wallpapers.readCurrent()
        onCurrentChanged: wallpapers.readCurrent()
        onWallpaperSet: path => {
            for (let i = 0; i < runAfterCommands.count; i++) {
                const process = runAfterCommands.objectAt(i) as Process;
                process.command = wallpapers.runAfter[i].split("{image}").join(path);
                process.run();
            }
        }
    }

    Instantiator {
        id: runAfterCommands

        model: wallpapers.runAfter

        // A process for each command in runAfter
        delegate: Process {}
    }

    component Card: Item {
        id: card

        required property int index
        readonly property bool random: index === 0
        readonly property var image: random ? null : library.images[index - 1]
        readonly property bool isCurrent: index - 1 === wallpapers.current && !random
        readonly property bool highlighted: GridView.isCurrentItem || cardHover.hovered

        width: wallpapers.cellWidth
        height: wallpapers.cellHeight

        Item {
            id: frame

            x: wallpapers.cardSpacing / 2
            y: wallpapers.cardSpacing / 2
            width: wallpapers.cardWidth
            height: wallpapers.cardHeight

            Rectangle {
                anchors.fill: parent
                radius: wallpapers.cardRadius
                color: wallpapers.placeholderColor
            }

            WallpaperThumbnail {
                id: thumbnail

                path: card.random ? (library.images[0]?.path ?? "") : card.image.path
                size: Qt.size(Math.round(frame.width * Screen.devicePixelRatio), Math.round(frame.height * Screen.devicePixelRatio))
            }

            Image {
                id: picture

                anchors.fill: parent
                visible: false
                source: thumbnail.source
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }

            Rectangle {
                id: mask

                anchors.fill: parent
                radius: wallpapers.cardRadius
                visible: false
                layer.enabled: true
            }

            MultiEffect {
                anchors.fill: parent
                source: picture
                visible: picture.status === Image.Ready
                maskEnabled: true
                maskSource: mask
                saturation: card.random ? -0.6 : 0
                brightness: card.random ? -0.25 : 0
            }

            Text {
                visible: card.random
                anchors.centerIn: parent
                text: "\ue8b1"
                color: "#ffffff"
                font.family: wallpapers.iconFont.family
                font.pixelSize: 26
            }

            Rectangle {
                anchors.fill: parent
                radius: wallpapers.cardRadius
                color: "transparent"
                border.width: card.isCurrent ? 2 : card.highlighted ? 2 : 0
                border.color: card.isCurrent ? wallpapers.selectedColor : wallpapers.theme.colors.border
            }

            Rectangle {
                visible: card.isCurrent
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 8
                width: 20
                height: 20
                radius: 10
                color: wallpapers.selectedColor

                Text {
                    anchors.centerIn: parent
                    text: "\ue73e"
                    color: wallpapers.theme.colors.textOnAccent
                    font.family: wallpapers.iconFont.family
                    font.pixelSize: 11
                }
            }
        }

        Text {
            anchors.left: frame.left
            anchors.right: frame.right
            anchors.top: frame.bottom
            anchors.topMargin: 6
            text: card.random ? qsTr("Random") : card.image.name
            elide: Text.ElideRight
            color: card.isCurrent || card.random ? wallpapers.textColor : wallpapers.secondaryColor
            font.family: wallpapers.nameFont.family
            font.pixelSize: wallpapers.nameFont.pixelSize
            font.weight: card.isCurrent || card.random ? 600 : 400
        }

        HoverHandler {
            id: cardHover

            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onTapped: (point, mouseButton) => {
                card.GridView.view.currentIndex = card.index;
                if (mouseButton === Qt.LeftButton || library.screenCount() < 2)
                    wallpapers.pick(card.index, -1);
                else
                    screenMenu.openFor(card.index, wallpapers.theme);
            }
        }

        Menu {
            id: screenMenu

            property int cardIndex: -1

            function openFor(index: int, theme: Theme) {
                screenMenu.cardIndex = index
                background.color = theme.menu.background
                background.border.color = theme.menu.border
                popup()
            }

            width: 180
            // An in-window popup: a native menu window would take focus, closing the panel
            popupType: Popup.Item

            background: Rectangle {
                id: background

                radius: wallpapers.theme.menu.radius
            }

            MenuItem {
                text: qsTr("Set on all screens")
                font: wallpapers.theme.menu.font
                onTriggered: wallpapers.pick(screenMenu.cardIndex, -1)
            }

            Repeater {
                model: library.screenCount()

                delegate: MenuItem {
                    required property int index
                    text: qsTr("Set on screen %1").arg(index + 1)
                    font: wallpapers.theme.menu.font
                    onTriggered: wallpapers.pick(screenMenu.cardIndex, index)
                }
            }
        }
    }

    Window {
        id: panel

        property real reveal: 0
        property real contentsShown: 0
        property int framesUntilHidden: 0
        readonly property real gridHeight: Math.round(wallpapers.visibleRows * wallpapers.cellHeight)
        readonly property real targetDepth: gridHeight + 2 * wallpapers.padding
        readonly property real shownDepth: Math.max(0, targetDepth * reveal)
        readonly property real start: wallpapers.fillet
        readonly property real length: wallpapers.columns * wallpapers.cellWidth + 2 * wallpapers.padding

        // Centered on the screen, hanging from the bar, tall enough for the panel's overshoot
        function place() {
            const origin = wallpapers.bar.mapToGlobal(0, 0);
            width = length + 2 * wallpapers.fillet;
            height = Math.ceil(targetDepth * 1.15);
            x = Math.round(origin.x + (wallpapers.bar.width - width) / 2);
            y = Math.round(origin.y + wallpapers.bar.height);
        }

        function point(along: real, across: real): string {
            return `${along} ${across}`;
        }

        function arc(radius: real, sweep: int, along: real, across: real): string {
            return `A ${radius} ${radius} 0 0 ${1 - sweep} ${point(along, across)}`;
        }

        // The panel with a curve into the bar at each end; a shallow panel is a rounded mound hanging from the bar
        function outline(): string {
            const d = shownDepth, s = start, l = length;
            if (d <= 0 || l <= 0)
                return "";
            const f = wallpapers.fillet;
            const c = Math.min(wallpapers.cornerRadius, l / 2);
            const reach = f + c;
            const run = d >= reach ? reach : Math.sqrt(reach * reach - (reach - d) * (reach - d));
            const meetAlong = run * f / reach;
            const meetAcross = f + (d - c - f) * f / reach;
            const first = s + c, last = s + l - c;
            const path = [`M ${point(first - run, 0)}`];
            if (d >= reach)
                path.push(arc(f, 0, s, f), `L ${point(s, d - c)}`);
            else
                path.push(arc(f, 0, first - run + meetAlong, meetAcross));
            path.push(arc(c, 1, first, d), `L ${point(last, d)}`);
            if (d >= reach)
                path.push(arc(c, 1, s + l, d - c), `L ${point(s + l, f)}`);
            else
                path.push(arc(c, 1, last + run - meetAlong, meetAcross));
            path.push(arc(f, 0, last + run, 0), "Z");
            return path.join(" ");
        }

        onActiveChanged: {
            if (!active && visible)
                wallpapers.close();
        }

        // While the cursor is on the panel it stays; leaving it closes, as leaving the strip does
        HoverHandler {
            onHoveredChanged: {
                if (hovered)
                    closeGuard.stop();
                else if (panel.visible)
                    closeGuard.restart();
            }
        }
        onAfterAnimating: {
            if (framesUntilHidden === 0)
                return;
            if (--framesUntilHidden === 0) {
                hide();
                reveal = 0;
                contentsShown = 0;
            } else {
                update();
            }
        }

        transientParent: null
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
        color: "transparent"
        title: "Frame Wallpapers"

        ParallelAnimation {
            id: enter

            NumberAnimation {
                target: panel
                property: "reveal"
                to: 1
                duration: wallpapers.spatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: wallpapers.spatialCurve
            }
            NumberAnimation {
                target: panel
                property: "contentsShown"
                to: 1
                duration: wallpapers.fadeDuration
                easing.type: Easing.OutCubic
            }
        }

        ParallelAnimation {
            id: exit

            NumberAnimation {
                target: panel
                property: "reveal"
                to: 0
                duration: wallpapers.spatialDuration * 0.7
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: panel
                property: "contentsShown"
                to: 0
                duration: wallpapers.fadeDuration * 0.7
                easing.type: Easing.InCubic
            }
            onFinished: {
                panel.framesUntilHidden = 2;
                panel.update();
            }
        }

        // A press beside the panel closes it
        MouseArea {
            anchors.fill: parent
            onPressed: mouse => {
                if (!body.contains(mapToItem(body, mouse.x, mouse.y)))
                    wallpapers.close();
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: wallpapers.panelColor
                strokeWidth: -1

                PathSvg {
                    path: panel.outline()
                }
            }
        }

        // The panel's body; the grid sits at its bottom, so it comes down out of the bar with it
        Item {
            id: body

            x: panel.start
            width: panel.length
            height: panel.shownDepth
            clip: true

            GridView {
                id: grid

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: wallpapers.padding
                height: panel.gridHeight
                opacity: panel.contentsShown
                clip: true
                cellWidth: wallpapers.cellWidth
                cellHeight: wallpapers.cellHeight
                boundsBehavior: Flickable.StopAtBounds
                keyNavigationEnabled: true
                model: library.images.length + 1
                delegate: Card {}
                ScrollBar.vertical: ScrollBar {}

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                        wallpapers.pick(currentIndex, -1);
                    else if (event.key === Qt.Key_Escape)
                        wallpapers.close();
                    else
                        return;
                    event.accepted = true;
                }
            }
        }
    }
}
