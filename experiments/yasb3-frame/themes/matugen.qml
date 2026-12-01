import QtQuick
import Yasb.Themes

Theme {
    colors {
        text: "#e1e2e8"
        textSecondary: Qt.alpha("#e1e2e8", 0.773)
        textTertiary: Qt.alpha("#e1e2e8", 0.53)
        textDisabled: Qt.alpha("#e1e2e8", 0.365)
        textOnAccent: "#111418"
        background: "#111418"
        backgroundSecondary: "#1c1f23"
        card: "#1c1f23"
        cardBorder: "#282b30"
        border: "#282b30"
        divider: "#282b30"
        hover: "#33363b"
        pressed: Qt.alpha("#e1e2e8", 0.04)
        selected: Qt.alpha("#e1e2e8", 0.06)
        control: Qt.alpha("#e1e2e8", 0.06)
        controlHover: Qt.alpha("#e1e2e8", 0.08)
        controlPressed: Qt.alpha("#e1e2e8", 0.03)
        controlBorder: Qt.alpha("#e1e2e8", 0.07)
        accent: "#7fa8d9"
        success: "#78e278"
        warning: "#eccf79"
        critical: "#ff7e71"
    }

    bar {
        background: colors.background
        border: colors.border
        font.family: "Maple Mono"
        font.pixelSize: 13
        iconFont.family: "Segoe Fluent Icons"
        iconFont.pixelSize: 16
        iconFont.weight: 600
    }

    popup {
        background: colors.background
        border: colors.border
        radius: 8
        gap: 8
        openDuration: 180
        closeDuration: 140
        font.family: "Maple Mono"
        iconFont.family: "Segoe Fluent Icons"
    }

    menu {
        background: colors.background
        border: colors.border
        radius: 8
        font.family: "Maple Mono"
        font.pixelSize: 12
        openDuration: 150
    }
}
