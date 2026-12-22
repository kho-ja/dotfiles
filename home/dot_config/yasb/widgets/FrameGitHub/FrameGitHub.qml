pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes

// GitHub notifications as a frame widget, adapted from YASB's Github widget: the logo with an unread
// badge on the left bar, the notification list in the bar's shared panel. The token comes from the
// file under tokenFile, or GITHUB_TOKEN; with neither, the panel offers YASB's device sign-in.
Item {
    id: github

    component PopupIcons: QtObject {
        property string markRead
        property string refresh
        property string open
    }

    component Settings: QtObject {
        required property Theme theme

        // A personal access token; empty signs in from the panel instead. The widget reads the file
        // under tokenFile first, then the GITHUB_TOKEN environment variable.
        property string token: ""
        // Milliseconds between fetches
        property int updateInterval: 300000
        property int maxNotifications: 50
        property bool onlyUnread: false
        property list<string> reasonFilters: []
        property bool showCommentCount: true
        // The logo and the unread badge
        property string icon: ""
        property int iconSize: 16
        property color textColor: theme.colors.text
        property color badgeColor: "#ff4545"
        property color unreadColor: "#58a6ff"
        // Text takes the theme's colour, and the bar's font; parts set in font replace the bar's
        property font font
        font.family: theme.bar.font.family
        font.pixelSize: theme.bar.font.pixelSize
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        // Hotkey that opens the panel, such as "alt+g"; empty for hover only
        property string hotkey: ""
        // The panel's text and colours
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupSecondaryBackgroundColor: theme.colors.backgroundSecondary
        property color popupDividerColor: theme.colors.divider
        property color popupHoverColor: theme.colors.hover
        property color popupSelectedColor: theme.colors.selected
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 12
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 11
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
        property font notificationFont
        notificationFont.family: theme.popup.font.family
        notificationFont.pixelSize: 13
        property font unreadNotificationFont
        unreadNotificationFont.family: theme.popup.font.family
        unreadNotificationFont.pixelSize: 13
        unreadNotificationFont.weight: 600
        property font signInFont
        signInFont.family: theme.popup.font.family
        signInFont.pixelSize: 16
        property font codeFont
        codeFont.family: theme.popup.font.family
        codeFont.pixelSize: 24
        codeFont.weight: 600
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        property int footerIconSize: 10
        readonly property PopupIcons popupIcons: PopupIcons {
            markRead: "done_all"
            refresh: "refresh"
            open: "open_in_new"
        }
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: github.theme
    }

    // var, not BarBase: the layout's popout panel lives on the Bar subclass
    property var layoutBar: bar

    property string tokenFile: "%USERPROFILE%\\.config\\yasb\\github.token"
    readonly property color errorColor: theme.dark ? "#ff9991" : "#b42318"
    property real now: Date.now()

    readonly property string resolvedToken: {
        const fromFile = FileStore.read(tokenFile).trim()
        if (fromFile !== "")
            return fromFile
        const fromEnv = Environment.value("GITHUB_TOKEN")
        return fromEnv ? fromEnv.trim() : ""
    }

    function format(template: string): string {
        return template.replace(/\{count\}/g, () => String(monitor.unreadCount))
    }

    function closePanel() {
        layoutBar?.popout?.close()
    }

    function age(timestamp: string): string {
        const seconds = Math.max(0, (now - Date.parse(timestamp)) / 1000)
        if (!Number.isFinite(seconds)) return ""
        if (seconds < 60) return "now"
        if (seconds < 3600) return `${Math.floor(seconds / 60)}m`
        if (seconds < 86400) return `${Math.floor(seconds / 3600)}h`
        return `${Math.floor(seconds / 86400)}d`
    }

    Component.onCompleted: settings.token = resolvedToken
    onResolvedTokenChanged: settings.token = resolvedToken

    GitHubNotifications {
        id: monitor

        token: github.settings.token
        updateInterval: github.settings.updateInterval
        maxNotifications: github.settings.maxNotifications
        onlyUnread: github.settings.onlyUnread
        reasonFilters: github.settings.reasonFilters
        showCommentCount: github.settings.showCommentCount
    }

    Hotkey {
        keys: github.settings.hotkey
        onActivated: github.layoutBar?.popout?.open(github)
    }

    Timer {
        interval: 20000
        repeat: true
        running: true
        onTriggered: github.now = Date.now()
    }

    // Enough for the logo and badge on the 48px bar
    implicitWidth: 24
    implicitHeight: 24

    component SvgIcon: IconImage {
        sourceSize: Qt.size(width, height)
    }

    Item {
        anchors.centerIn: parent
        implicitWidth: github.settings.iconSize
        implicitHeight: github.settings.iconSize

        // The GitHub logo while no glyph is set, thicker when the icon font is bold
        SvgIcon {
            anchors.fill: parent
            visible: github.settings.icon === ""
            source: github.settings.icon === "" ? Qt.resolvedUrl(github.settings.iconFont.weight >= Font.DemiBold ? "icons/github-bold.svg"
                : "icons/github.svg") : ""
            color: github.settings.textColor
            opacity: monitor.needsSignIn ? 0.55 : 1
        }

        Text {
            anchors.centerIn: parent
            visible: github.settings.icon !== ""
            text: github.settings.icon
            textFormat: Text.PlainText
            color: github.settings.textColor
            opacity: monitor.needsSignIn ? 0.55 : 1
            font.family: github.settings.iconFont.family
            font.weight: github.settings.iconFont.weight
            font.variableAxes: github.settings.iconFont.variableAxes
            font.pixelSize: github.settings.iconSize
        }

        Rectangle {
            x: parent.width - 5
            y: -1
            width: 6
            height: 6
            radius: 3
            visible: monitor.unreadCount > 0
            color: github.settings.badgeColor
        }
    }

    component FilterChip: Text {
        id: chip

        property bool checked: false

        signal clicked

        leftPadding: 10
        rightPadding: 10
        topPadding: 4
        bottomPadding: 4
        color: checked || chipArea.containsMouse ? github.settings.popupTextColor : github.settings.popupSecondaryTextColor
        opacity: enabled ? 1 : 0.4
        font: github.settings.popupSmallFont
        Accessible.role: Accessible.RadioButton
        Accessible.checked: checked
        Accessible.onPressAction: chip.clicked()

        Rectangle {
            anchors.fill: parent
            z: -1
            radius: height / 2
            color: chip.checked ? github.settings.popupSelectedColor : chipArea.containsMouse ? github.settings.popupHoverColor : "transparent"
        }

        MouseArea {
            id: chipArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    component IconButton: Item {
        id: button

        property string glyph
        property int iconSize: 14
        property bool checked: false
        property string tip

        signal clicked

        implicitWidth: iconSize + 12
        implicitHeight: iconSize + 12
        opacity: enabled ? 1 : 0.4
        Accessible.role: Accessible.Button
        Accessible.name: tip
        Accessible.onPressAction: button.clicked()
        ToolTip.visible: area.containsMouse && tip !== ""
        ToolTip.delay: 500
        ToolTip.text: tip

        Rectangle {
            anchors.fill: parent
            radius: 4
            color: area.containsMouse ? github.settings.popupHoverColor : button.checked ? github.settings.popupSelectedColor : "transparent"
        }

        Text {
            anchors.centerIn: parent
            text: button.glyph
            color: github.settings.popupTextColor
            opacity: button.checked || area.containsMouse ? 1 : 0.6
            font.family: github.settings.popupIconFont.family
            font.weight: github.settings.popupIconFont.weight
            font.variableAxes: github.settings.popupIconFont.variableAxes
            font.pixelSize: button.iconSize
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: button.clicked()
        }
    }

    property Component popout: Component {
        Item {
            implicitWidth: 424
            implicitHeight: 624

            RowLayout {
                id: toolbar
                x: 16; y: 12
                width: parent.width - 26
                height: 26
                spacing: 2

                Text {
                    Layout.rightMargin: 10
                    text: "GitHub"
                    color: github.settings.popupTextColor
                    font: github.settings.popupTitleFont
                }
                FilterChip {
                    text: "All"
                    checked: !monitor.onlyUnread
                    enabled: !monitor.needsSignIn
                    onClicked: monitor.onlyUnread = false
                    Accessible.name: "All notifications"
                }
                FilterChip {
                    text: `Unread${monitor.unreadCount ? ` ${monitor.unreadCount}` : ""}`
                    checked: monitor.onlyUnread
                    enabled: !monitor.needsSignIn
                    onClicked: monitor.onlyUnread = true
                    Accessible.name: `Unread notifications, ${monitor.unreadCount}`
                }
                Item { Layout.fillWidth: true }
                IconButton {
                    glyph: github.settings.popupIcons.markRead
                    tip: "Mark all as read"
                    enabled: monitor.unreadCount > 0 && !monitor.needsSignIn
                    onClicked: monitor.markAllRead()
                }
                IconButton {
                    glyph: github.settings.popupIcons.refresh
                    tip: "Refresh"
                    enabled: !monitor.loading && !monitor.needsSignIn
                    onClicked: monitor.refresh()
                }
            }
            // The header's bottom line
            Rectangle {
                id: headerLine
                y: toolbar.y + toolbar.height + 10
                width: parent.width
                height: 1
                color: github.settings.popupDividerColor
            }

            Rectangle {
                id: footerLink
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 40
                color: footerArea.containsMouse ? Qt.tint(github.settings.popupSecondaryBackgroundColor, github.settings.popupHoverColor) : github.settings.popupSecondaryBackgroundColor
                Accessible.role: Accessible.Link
                Accessible.name: "Open notifications on GitHub"
                Accessible.onPressAction: {
                    Qt.openUrlExternally("https://github.com/notifications")
                    github.closePanel()
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: github.settings.popupDividerColor
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 15
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Open notifications on GitHub"
                    color: footerArea.containsMouse ? github.settings.popupTextColor : github.settings.popupSecondaryTextColor
                    font: github.settings.popupSmallFont
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: github.settings.popupIcons.open
                    color: github.settings.popupTextColor
                    opacity: footerArea.containsMouse ? 1 : 0.75
                    font.family: github.settings.popupIconFont.family
                    font.weight: github.settings.popupIconFont.weight
                    font.variableAxes: github.settings.popupIconFont.variableAxes
                    font.pixelSize: github.settings.footerIconSize
                }

                MouseArea {
                    id: footerArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Qt.openUrlExternally("https://github.com/notifications")
                        github.closePanel()
                    }
                }
            }

            Text {
                id: refreshError
                x: 18
                anchors.bottom: footerLink.top
                anchors.bottomMargin: 10
                width: parent.width - 36
                visible: monitor.error !== "" && !monitor.needsSignIn && monitor.notifications.length > 0
                text: monitor.error
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                maximumLineCount: 3
                elide: Text.ElideRight
                color: github.errorColor
                font: github.settings.popupSmallFont
            }

            ListView {
                id: list
                x: 8; y: headerLine.y + headerLine.height + 8
                width: parent.width - 16
                height: (refreshError.visible ? refreshError.y : footerLink.y) - y - 8
                clip: true
                visible: !monitor.needsSignIn
                model: monitor.notifications
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {}
                delegate: Item {
                    id: row
                    required property var modelData
                    // Closes the panel first: opening an unread notification marks it read, which replaces the list
                    // and destroys this row
                    function open() {
                        github.closePanel()
                        monitor.openNotification(modelData.id)
                    }
                    width: list.width
                    height: detailsText.y + detailsText.height + 10
                    Accessible.role: Accessible.Button
                    Accessible.name: `${modelData.statusLabel}: ${modelData.title}`
                    Accessible.onPressAction: open()
                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        color: github.settings.popupTextColor
                        opacity: rowMouse.containsMouse ? 0.07 : 0
                    }
                    Image {
                        x: 10; y: 11; width: 16; height: 16
                        sourceSize: Qt.size(16, 16)
                        source: Qt.resolvedUrl(`icons/${row.modelData.statusKey}.svg`)
                    }
                    Text {
                        id: subjectTitle
                        x: 38; y: 9; width: parent.width - 56
                        text: row.modelData.title
                        textFormat: Text.PlainText
                        color: github.settings.popupTextColor
                        font: row.modelData.unread ? github.settings.unreadNotificationFont : github.settings.notificationFont
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    Text {
                        id: detailsText
                        x: 38; y: subjectTitle.y + subjectTitle.height + 3
                        width: timestampLabel.x - x - 8
                        text: row.modelData.details ?? ""
                        textFormat: Text.PlainText
                        color: github.settings.popupSecondaryTextColor
                        font: github.settings.popupSmallFont
                        elide: Text.ElideRight
                    }
                    Text {
                        id: timestampLabel
                        anchors.right: parent.right; anchors.rightMargin: 12
                        y: detailsText.y
                        text: github.age(row.modelData.updated_at)
                        color: github.settings.popupSecondaryTextColor
                        font: github.settings.popupSmallFont
                    }
                    Rectangle {
                        x: parent.width - 11; y: 16
                        width: 5; height: 5; radius: 3
                        visible: row.modelData.unread
                        color: github.settings.unreadColor
                    }
                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: row.open()
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                width: parent.width - 48
                spacing: 12
                visible: monitor.needsSignIn || monitor.authBusy
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: monitor.authCode ? monitor.authCode : monitor.authBusy ? "Connecting to GitHub..." : "Sign in to GitHub"
                    color: github.settings.popupTextColor
                    font: monitor.authCode ? github.settings.codeFont : github.settings.signInFont
                }
                Text {
                    width: parent.width
                    text: monitor.authCode ? "Enter this code on GitHub to authorize YASB."
                        : monitor.error || "Connect your account to see notifications."
                    textFormat: Text.PlainText
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: github.settings.popupSecondaryTextColor
                    font: github.settings.popupSmallFont
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8
                    Button { text: "Sign in"; visible: !monitor.authBusy; onClicked: monitor.signIn() }
                    Button { text: "Copy code"; visible: monitor.authCode !== ""; onClicked: monitor.copyCode() }
                    Button { text: "Open GitHub"; visible: monitor.authCode !== ""; onClicked: monitor.openSignInPage() }
                    Button { text: "Cancel"; flat: true; visible: monitor.authBusy; onClicked: monitor.cancelSignIn() }
                }
            }

            Column {
                anchors.centerIn: parent
                width: parent.width - 48
                spacing: 12
                visible: !monitor.needsSignIn && !monitor.authBusy && monitor.notifications.length === 0
                BusyIndicator {
                    anchors.horizontalCenter: parent.horizontalCenter
                    running: monitor.loading && visible
                    visible: monitor.loading
                    width: 28; height: 28
                }
                Text {
                    width: parent.width
                    text: monitor.loading ? "Fetching notifications..."
                        : monitor.error ? "Notifications could not be fetched."
                        : monitor.onlyUnread ? "No unread notifications" : "No notifications"
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: github.settings.popupSecondaryTextColor
                    font: github.settings.popupFont
                }
                Text {
                    width: parent.width
                    visible: monitor.error !== "" && !monitor.loading
                    text: monitor.error
                    textFormat: Text.PlainText
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: github.errorColor
                    font: github.settings.popupSmallFont
                }
            }
        }
    }
}
