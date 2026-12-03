pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes

// The todo list as a frame widget: an open-over-total count on the left bar, the task list in the
// bar's shared panel. Tasks live in the same todo.json YASB 2's TodoWidget used, so the old list
// carries over: an array of {id, title, description, category, created_at, completed, order}.
Item {
    id: todo

    component Settings: QtObject {
        required property Theme theme

        // The count on the bar, "{open}/{total}"
        property string label: "\uf0ae"
        property color textColor: theme.colors.text
        property color accentColor: theme.colors.accent
        property color secondaryColor: theme.colors.textSecondary
        property color dividerColor: theme.colors.divider
        property color hoverColor: theme.colors.hover
        property color selectedColor: theme.colors.selected
        property color cardColor: theme.colors.card
        property color cardBorderColor: theme.colors.cardBorder
        // Hotkey that opens the panel, such as "alt+t"; empty for hover only
        property string hotkey: ""
        property font barFont
        barFont.family: theme.bar.font.family
        barFont.pixelSize: theme.bar.font.pixelSize
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 11
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: todo.theme
    }

    // var, not BarBase: the layout's popout panel lives on the Bar subclass
    property var layoutBar: bar

    readonly property string file: "%USERPROFILE%\\.config\\yasb\\todo.json"
    readonly property var categoryLabels: ({
        "default": "General",
        "soon": "Complete soon",
        "today": "End of day",
        "urgent": "Urgent",
        "important": "Important"
    })

    property var tasks: []
    property string categoryFilter: ""

    readonly property int openCount: tasks.filter(t => !t.completed).length
    readonly property var visibleTasks: tasks
        .filter(t => categoryFilter === "" || t.category === categoryFilter)
        .slice()
        .sort((a, b) => (b.order ?? 0) - (a.order ?? 0))

    function load() {
        const raw = FileStore.read(file)
        if (raw.trim() === "")
            return
        try {
            tasks = JSON.parse(raw)
        } catch (e) {
            console.warn("Todo: could not parse", file, e)
        }
    }

    function save() {
        if (!FileStore.write(file, JSON.stringify(tasks, null, 2)))
            console.warn("Todo: could not write", file)
    }

    function add(title: string, category: string) {
        if (title.trim() === "")
            return
        const nextOrder = tasks.reduce((max, t) => Math.max(max, t.order ?? 0), 0) + 1
        tasks = [{ id: Date.now(), title: title.trim(), description: "", category: category,
            created_at: new Date().toISOString(), completed: false, order: nextOrder }, ...tasks]
        save()
    }

    function toggle(index: int) {
        const task = visibleTasks[index]
        if (!task)
            return
        const copy = tasks.slice()
        const at = copy.indexOf(task)
        copy[at] = Object.assign({}, task, { completed: !task.completed })
        tasks = copy
        save()
    }

    function remove(index: int) {
        const task = visibleTasks[index]
        if (!task)
            return
        tasks = tasks.filter(t => t !== task)
        save()
    }

    function openPanel() {
        const panel = layoutBar?.popout
        if (!panel)
            return
        if (panel.widget === todo && panel.visible)
            panel.close()
        else
            panel.open(todo)
    }

    Component.onCompleted: load()

    // Size from the bar row, so the label and count are never clipped; the row is
    // centered in whatever the slot gives it and this creates no loop back into the row
    implicitWidth: Math.max(28, barRow.implicitWidth)
    implicitHeight: Math.max(28, barRow.implicitHeight)

    Hotkey {
        keys: todo.settings.hotkey
        onActivated: todo.openPanel()
    }

    Row {
        id: barRow

        anchors.centerIn: parent
        spacing: 4

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: todo.settings.label
            color: todo.settings.textColor
            font.family: todo.settings.iconFont.family
            font.weight: todo.settings.iconFont.weight
            font.variableAxes: todo.settings.iconFont.variableAxes
            font.pixelSize: todo.settings.iconSize
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: todo.openCount > 0
            text: `${todo.openCount}`
            color: todo.settings.accentColor
            font.family: todo.settings.barFont.family
            font.pixelSize: todo.settings.barFont.pixelSize
            font.weight: 600
        }
    }

    property Component popout: Component {
        Item {
            // Fits the content between a floor and a cap: the row and filters set the least
            // width, long titles widen the panel, and the list scrolls past the cap
            implicitWidth: Math.min(Math.max(300, contentCol.implicitWidth + 32), 480)
            // The content's height plus its 16px margins, which anchors.margins does not add
            implicitHeight: contentCol.implicitHeight + 32

            ColumnLayout {
                id: contentCol

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 16
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: "Todos"
                        font: todo.settings.popupTitleFont
                        color: todo.settings.textColor
                    }

                    Text {
                        text: `${todo.tasks.filter(t => !t.completed).length} open of ${todo.tasks.length}`
                        font: todo.settings.popupSmallFont
                        color: todo.settings.secondaryColor
                    }
                }

                // The category filter; All shows every task
                Row {
                    spacing: 4

                    Repeater {
                        model: ["", "default", "soon", "today", "urgent", "important"]

                        Text {
                            required property string modelData

                            readonly property bool checked: todo.categoryFilter === modelData

                            leftPadding: 10
                            rightPadding: 10
                            topPadding: 4
                            bottomPadding: 4
                            text: modelData === "" ? "All" : todo.categoryLabels[modelData]
                            color: checked || area.containsMouse ? todo.settings.textColor : todo.settings.secondaryColor
                            font: todo.settings.popupSmallFont
                            opacity: enabled ? 1 : 0.4

                            Rectangle {
                                anchors.fill: parent
                                z: -1
                                radius: height / 2
                                color: parent.checked ? todo.settings.selectedColor : area.containsMouse ? todo.settings.hoverColor : "transparent"
                            }

                            MouseArea {
                                id: area
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: todo.categoryFilter = parent.modelData
                            }
                        }
                    }
                }

                // New task: type and press Enter; it lands in the category shown by the filter, or General
                TextField {
                    id: field

                    Layout.fillWidth: true
                    placeholderText: "New task, Enter to add"
                    placeholderTextColor: todo.settings.secondaryColor
                    color: todo.settings.textColor
                    font: todo.settings.popupFont
                    leftPadding: 10
                    rightPadding: 10
                    topPadding: 8
                    bottomPadding: 8
                    background: Rectangle {
                        radius: 8
                        color: todo.settings.cardColor
                        border.width: 1
                        border.color: todo.settings.cardBorderColor
                    }
                    onAccepted: {
                        todo.add(text, todo.categoryFilter === "" ? "default" : todo.categoryFilter)
                        field.clear()
                    }
                }

                ListView {
                    id: list

                    Layout.fillWidth: true
                    implicitHeight: Math.min(contentHeight, 352)
                    interactive: contentHeight > 352
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    model: todo.visibleTasks
                    ScrollBar.vertical: ScrollBar {}

                    delegate: Item {
                        id: row

                        required property var modelData
                        required property int index

                        width: list.width
                        height: 40

                        Rectangle {
                            anchors.fill: parent
                            radius: 6
                            color: rowMouse.containsMouse ? todo.settings.hoverColor : "transparent"
                        }

                        // Click the circle to complete or reopen the task
                        Rectangle {
                            x: 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16
                            height: 16
                            radius: 8
                            color: row.modelData.completed ? todo.settings.accentColor : "transparent"
                            border.width: 1
                            border.color: row.modelData.completed ? todo.settings.accentColor : todo.settings.secondaryColor

                            Text {
                                anchors.centerIn: parent
                                visible: row.modelData.completed
                                text: "\ue73e"
                                color: todo.settings.textColor
                                font.family: todo.settings.iconFont.family
                                font.pixelSize: 10
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: todo.toggle(row.index)
                            }
                        }

                        Column {
                            x: 34
                            width: parent.width - 76
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                width: parent.width
                                text: row.modelData.title
                                elide: Text.ElideRight
                                color: row.modelData.completed ? todo.settings.secondaryColor : todo.settings.textColor
                                font.family: todo.settings.popupFont.family
                                font.pixelSize: todo.settings.popupFont.pixelSize
                                font.strikeout: row.modelData.completed
                            }

                            Text {
                                text: todo.categoryLabels[row.modelData.category] ?? row.modelData.category
                                color: todo.settings.secondaryColor
                                font: todo.settings.popupSmallFont
                            }
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: "\ue74d"
                            color: removeArea.containsMouse ? todo.settings.textColor : todo.settings.secondaryColor
                            opacity: removeArea.containsMouse ? 1 : 0.6
                            font.family: todo.settings.iconFont.family
                            font.weight: todo.settings.iconFont.weight
                            font.variableAxes: todo.settings.iconFont.variableAxes
                            font.pixelSize: 12

                            MouseArea {
                                id: removeArea
                                anchors.fill: parent
                                anchors.margins: -6
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: todo.remove(row.index)
                            }
                        }

                        // Hover only: a MouseArea that takes presses would steal the checkbox's clicks
                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.NoButton
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: todo.visibleTasks.length === 0
                    text: todo.categoryFilter === "" ? "No tasks" : "No tasks in " + (todo.categoryLabels[todo.categoryFilter] ?? todo.categoryFilter)
                    horizontalAlignment: Text.AlignHCenter
                    color: todo.settings.secondaryColor
                    font: todo.settings.popupFont
                }
            }
        }
    }
}
