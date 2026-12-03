pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Themes

// Memory in use as a ring with the percentage inside, for a vertical bar. Used, available and swap memory, and the
// last minutes' graph, show in the bar's shared panel.
Item {
    id: memory

    required property BarBase bar
    readonly property Theme theme: bar.theme

    property int updateInterval: 5000
    property int ringSize: 28
    property real ringWidth: 2.5
    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property color trackColor: theme.colors.divider
    property color ringColor: theme.colors.accent
    property color highColor: theme.colors.critical
    // At or above this percentage the ring takes highColor
    property int highThreshold: 90
    property font valueFont
    valueFont.family: theme.bar.font.family
    valueFont.pixelSize: 10
    valueFont.weight: 600
    property font popupFont
    popupFont.family: theme.popup.font.family
    popupFont.pixelSize: 12

    property list<real> history: []
    readonly property var virtualMemory: monitor.data.virtual
    readonly property var swapMemory: monitor.data.swap
    readonly property real percent: virtualMemory.percent
    readonly property color levelColor: percent >= highThreshold ? highColor : ringColor

    // Takes no room on the bar; the hotkey grows the shared popout out of the right bar
    property string hotkey: "alt+m"
    // var, not BarBase: the layout's popout panel lives on the Bar subclass
    property var layoutBar: bar

    // Thin centre strip: hovering it opens the shared popout, which auto-closes when
    // the cursor leaves both strip and panel (Popout.qml's close timer)
    implicitWidth: 4
    implicitHeight: 56

    function toggle() {
        const panel = layoutBar?.popout
        if (!panel)
            return
        if (panel.widget === memory && panel.visible)
            panel.close()
        else
            panel.open(memory)
    }

    Hotkey {
        keys: memory.hotkey
        onActivated: memory.toggle()
    }

    function gigabytes(bytes: real): string {
        return (bytes / 1024 ** 3).toFixed(1)
    }

    property Component popout: Component {
        ColumnLayout {
            spacing: 6

            Text {
                text: qsTr("Memory")
                color: memory.secondaryColor
                font.family: memory.popupFont.family
                font.pixelSize: 12
            }

            Text {
                text: `${Math.round(memory.percent)}%`
                color: memory.textColor
                font.family: memory.popupFont.family
                font.pixelSize: 28
                font.weight: 600
            }

            // The last 60 readings, newest on the right
            Shape {
                Layout.preferredWidth: 240
                Layout.preferredHeight: 48
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: memory.levelColor
                    strokeWidth: 1.5
                    fillColor: "transparent"

                    PathPolyline {
                        path: memory.history.map((value, index) => Qt.point(index * 240 / 59, 48 - value / 100 * 46 - 1))
                    }
                }
            }

            Text {
                Layout.topMargin: 4
                text: qsTr("%1 of %2 GB in use").arg(memory.gigabytes(memory.virtualMemory.used)).arg(memory.gigabytes(memory.virtualMemory.total))
                color: memory.secondaryColor
                font.family: memory.popupFont.family
                font.pixelSize: 12
            }

            Text {
                text: qsTr("%1 GB available").arg(memory.gigabytes(memory.virtualMemory.available))
                color: memory.secondaryColor
                font.family: memory.popupFont.family
                font.pixelSize: 12
            }

            Text {
                text: qsTr("Swap %1 of %2 GB").arg(memory.gigabytes(memory.swapMemory.used)).arg(memory.gigabytes(memory.swapMemory.total))
                color: memory.secondaryColor
                font.family: memory.popupFont.family
                font.pixelSize: 12
            }
        }
    }


    MemoryMonitor {
        id: monitor

        updateInterval: memory.updateInterval
        onDataChanged: memory.history = [...memory.history, monitor.data.virtual.percent].slice(-60)
    }

    // Bar visuals are hidden: the widget is only a hover strip for the shared popout
    Shape { visible: false
        anchors.centerIn: parent
        width: memory.ringSize
        height: memory.ringSize
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: memory.trackColor
            strokeWidth: memory.ringWidth
            fillColor: "transparent"

            PathAngleArc {
                centerX: memory.ringSize / 2
                centerY: memory.ringSize / 2
                radiusX: (memory.ringSize - memory.ringWidth) / 2
                radiusY: radiusX
                startAngle: 0
                sweepAngle: 360
            }
        }

        ShapePath {
            strokeColor: memory.levelColor
            strokeWidth: memory.ringWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: memory.ringSize / 2
                centerY: memory.ringSize / 2
                radiusX: (memory.ringSize - memory.ringWidth) / 2
                radiusY: radiusX
                startAngle: -90
                sweepAngle: 360 * Math.min(1, memory.percent / 100)
            }
        }
    }

    Text { visible: false
        anchors.centerIn: parent
        text: Math.round(memory.percent)
        color: memory.textColor
        font.family: memory.valueFont.family
        font.pixelSize: memory.valueFont.pixelSize
        font.weight: memory.valueFont.weight
    }
}
