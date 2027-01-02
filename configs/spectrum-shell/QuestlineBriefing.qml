import QtQuick
import QtQuick.Layouts

// Resumen del equipo: qué está atorado, qué vence y quién lleva cuánto.
ColumnLayout {
    id: briefing
    required property var theme
    required property color accent
    property string campaignId: ""
    property var tasks: []
    property var details: ({})
    property var blockers: ({})
    property var members: []
    property string group: "blocked"
    readonly property var open: tasks.filter(item => item.project_id === campaignId && !item.completed)
    readonly property var groups: {
        const today = Qt.formatDate(new Date(), "yyyy-MM-dd"), week = new Date();
        week.setDate(week.getDate() + 7);
        const limit = Qt.formatDate(week, "yyyy-MM-dd");
        const due = item => (item.due_date || "").slice(0, 10), detail = item => details[item.id] || {stance:"", assignees:[]};
        return [
            {key:"blocked", name:qsTranslate("Spectrum", "Blocked"), items:open.filter(item => detail(item).stance === "Blocked" || (blockers[item.id] || []).some(blocker => !blocker.completed))},
            {key:"review", name:qsTranslate("Spectrum", "In review"), items:open.filter(item => detail(item).stance === "Review")},
            {key:"overdue", name:qsTranslate("Spectrum", "Overdue"), items:open.filter(item => due(item) && due(item) < today)},
            {key:"soon", name:qsTranslate("Spectrum", "Due this week"), items:open.filter(item => due(item) >= today && due(item) <= limit)},
            {key:"unassigned", name:qsTranslate("Spectrum", "Unassigned"), items:open.filter(item => !detail(item).assignees.length)}];
    }
    readonly property var shown: groups.find(item => item.key === group)
    signal taskChosen(var task)
    spacing: 8

    function load(member): int { return open.filter(item => ((details[item.id] || {}).bearers || []).includes(member.identity)).length; }
    component Label: Text {
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: briefing.theme.colors.foreground
        font { family: briefing.theme.fontFamily; pixelSize: briefing.theme.fontSize }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: width >= 560 ? 5 : 3
        columnSpacing: 6
        rowSpacing: 6
        Repeater {
            model: briefing.groups
            Rectangle {
                id: card
                required property var modelData
                readonly property bool chosen: briefing.group === modelData.key
                objectName: "questline-briefing-" + modelData.key
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: cardContent.implicitHeight + 16
                radius: 10
                color: briefing.theme.colors.surface_alt
                border.color: briefing.accent
                border.width: chosen ? 1 : 0
                ColumnLayout {
                    id: cardContent
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 8 }
                    spacing: 0
                    Label { text: card.modelData.items.length; color: briefing.accent; font.bold: true; font.pixelSize: briefing.theme.fontSize + 9 }
                    Label { Layout.fillWidth: true; text: card.modelData.name }
                }
                KeyboardAction { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; Accessible.name: card.modelData.name; onActivated: briefing.group = card.modelData.key }
            }
        }
    }
    ListView {
        objectName: "questline-briefing-tasks"
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 5
        boundsBehavior: Flickable.StopAtBounds
        model: briefing.shown.items
        delegate: Rectangle {
            id: row
            required property var modelData
            width: ListView.view.width
            implicitHeight: 36
            radius: 8
            color: briefing.theme.colors.surface_alt
            RowLayout {
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                Label { Layout.fillWidth: true; text: row.modelData.title }
                Label { text: (row.modelData.due_date || "").slice(0, 10); color: briefing.theme.colors.muted }
            }
            KeyboardAction { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; Accessible.name: row.modelData.title; onActivated: briefing.taskChosen(row.modelData) }
        }
    }
    Flow {
        Layout.fillWidth: true
        spacing: 14
        Repeater {
            model: briefing.members.filter(item => !!item.identity)
            Label { required property var modelData; text: modelData.name + "  " + briefing.load(modelData); color: briefing.load(modelData) ? briefing.theme.colors.foreground : briefing.theme.colors.muted }
        }
    }
}
