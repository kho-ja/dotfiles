import QtQuick
import QtQuick.Shapes
import Yasb.Bar

// One layout for the four bars of a frame around the screen: the left bar holds the widgets, the top, right and
// bottom bars are thin borders. The left and right bars draw the rounded inner corners past their own edge, so
// frameWidth must match the thickness of the top and bottom bars in config.yaml.
// A widget that declares `property Component popout` shows it in the bar's shared panel (Popout.qml), drawn in
// this bar's color, so keep the color opaque and backdrop off.
Bar {
    id: frame

    property real frameWidth: 10
    property real cornerRadius: 18

    // How far the window reaches past the bar's inner edge for the corners
    readonly property real edgeRadius: vertical ? frameWidth + cornerRadius : 0

    property Popout popout: Popout {
        bar: frame
    }

    // The widget with a popout at a point in the window, or null
    function popoutWidgetAt(position: point): Item {
        for (const slot of slots) {
            for (const loader of slot.content.children) {
                const item = (loader as Loader)?.item as Item
                if (item && item.popout && loader.visible && loader.contains(loader.mapFromItem(null, position)))
                    return item
            }
        }
        return null
    }

    // The top and bottom corners on the bar's inner side, each with the strip it shares with the border
    function corners(): string {
        const t = frameWidth, r = cornerRadius, reach = edgeRadius, h = height
        const left = edge === "left"
        const x = left ? width : 0
        const s = left ? 1 : -1
        const sweep = left ? 0 : 1
        return `M ${x} 0 L ${x + s * reach} 0 L ${x + s * reach} ${t} L ${x + s * r} ${t} `
            + `A ${r} ${r} 0 0 ${sweep} ${x} ${t + r} Z `
            + `M ${x} ${h} L ${x + s * reach} ${h} L ${x + s * reach} ${h - t} L ${x + s * r} ${h - t} `
            + `A ${r} ${r} 0 0 ${1 - sweep} ${x} ${h - t - r} Z`
    }

    color: theme.colors.background
    radius: 0
    padding: 12
    spacing: 14

    Component.onDestruction: popout.hide()

    HoverHandler {
        onPointChanged: frame.popout.hoveredWidget = hovered ? frame.popoutWidgetAt(point.scenePosition) : null
        onHoveredChanged: {
            if (!hovered)
                frame.popout.hoveredWidget = null
        }
    }

    Shape {
        parent: frame
        anchors.fill: parent
        visible: frame.vertical
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: frame.color
            strokeWidth: -1

            PathSvg {
                path: frame.corners()
            }
        }
    }
}
