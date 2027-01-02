import QtQuick
import QtQuick.Layouts

Item {
    id: view
    required property var theme
    required property color accent
    // "history" o "realm"
    required property string section
    property var snapshot: ({})
    property bool busy: false
    property real askedAt: 0
    readonly property var events: snapshot.history || []
    readonly property var realm: snapshot.realm || []
    readonly property var chapter: snapshot.chapter || null
    readonly property var reached: snapshot.chapter_progress || ({})
    readonly property int chapterPercent: {
        if (!chapter) return 0;
        let done = 0, goal = 0;
        for (const item of chapter.objectives) { done += Math.min(item.target, reached[item.id] || 0); goal += item.target; }
        return goal ? Math.floor(done * 100 / goal) : 0;
    }
    signal actionRequested(var payload)
    onSectionChanged: refreshIfOld()
    onVisibleChanged: refreshIfOld()
    Component.onCompleted: refreshIfOld()

    function refreshIfOld(): void {
        if (section === "realm" && visible && chapter && !busy && Date.now() - askedAt > 300000) refresh();
    }
    function refresh(): void {
        askedAt = Date.now();
        actionRequested({action:"refresh_realm"});
    }
    function dayName(day): string {
        const parts = day.split("-").map(Number);
        return parts.length === 3 ? new Date(parts[0], parts[1] - 1, parts[2]).toLocaleDateString(Qt.locale(), Locale.LongFormat) : "";
    }
    function eventName(type): string {
        return ({
            "Spawn Quest": qsTranslate("Spectrum", "Task created"), "Spawn Task Quest": qsTranslate("Spectrum", "Task created"),
            "Complete Quest": qsTranslate("Spectrum", "Task finished"), "Complete Task Quest": qsTranslate("Spectrum", "Task finished"),
            "Resolve Hero Quest": qsTranslate("Spectrum", "Task finished"), "Resolve Hero Task Quest": qsTranslate("Spectrum", "Task finished"),
            "Spawn Step": qsTranslate("Spectrum", "Step created"), "Spawn Step Quest": qsTranslate("Spectrum", "Step created"),
            "Complete Step Quest": qsTranslate("Spectrum", "Step finished"), "Step Completion Bonus": qsTranslate("Spectrum", "Steps bonus"),
            "Write New Scroll Note": qsTranslate("Spectrum", "Scroll written"), "Edit Scroll Note": qsTranslate("Spectrum", "Scroll edited"),
            "Daily Quest": qsTranslate("Spectrum", "Daily adventure"), "Quest Chain Completed": qsTranslate("Spectrum", "All daily adventures"),
            "Sidequest Completed": qsTranslate("Spectrum", "Sidequest"), "Ritual Completed": qsTranslate("Spectrum", "Sidequest"),
            "Focus Session Complete": qsTranslate("Spectrum", "Focus session"), "hydration_daily_target": qsTranslate("Spectrum", "Water goal"),
            "Milestone Met": qsTranslate("Spectrum", "Milestone"), "Daily Reflection Logged": qsTranslate("Spectrum", "Reflection"),
            "Class Quest": qsTranslate("Spectrum", "Class quest"), "Tree Watered": qsTranslate("Spectrum", "Tree watered"),
            "Complete Campaign": qsTranslate("Spectrum", "Campaign completed"), "Complete Project": qsTranslate("Spectrum", "Campaign completed"),
            "Streak Milestone": qsTranslate("Spectrum", "Streak"), "Streak Bonus XP": qsTranslate("Spectrum", "Streak")
        })[type] || type;
    }
    component Label: Text {
        textFormat: Text.PlainText
        color: view.theme.colors.foreground
        font { family: view.theme.fontFamily; pixelSize: view.theme.fontSize }
    }
    component Card: Rectangle {
        default property alias content: holder.data
        property string heading: ""
        property string figure: ""
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 1
        Layout.preferredHeight: 1
        radius: 16
        color: view.theme.colors.background
        ColumnLayout {
            id: holder
            anchors { fill: parent; margins: 14 }
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                Label { Layout.fillWidth: true; text: parent.parent.parent.heading; font.bold: true; elide: Text.ElideRight }
                Label { text: parent.parent.parent.figure; color: view.accent; font.bold: true; font.pixelSize: view.theme.fontSize + 7 }
            }
        }
    }

    Card {
        anchors.fill: parent
        visible: view.section === "history"
        heading: qsTranslate("Spectrum", "Last seven days")
        figure: "+" + (view.snapshot.week_xp || 0) + " XP"
        Label { visible: view.events.length === 0; Layout.fillWidth: true; wrapMode: Text.Wrap; color: view.theme.colors.muted; text: qsTranslate("Spectrum", "Your history begins with your first task.") }
        ListView {
            objectName: "questline-history"
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            model: view.events
            delegate: ColumnLayout {
                id: event
                required property var modelData
                required property int index
                readonly property bool startsDay: index === 0 || view.events[index - 1].day !== modelData.day
                width: ListView.view.width
                spacing: 6
                Label {
                    objectName: "questline-history-day-" + event.index
                    Layout.topMargin: event.index ? 8 : 0
                    visible: event.startsDay
                    text: view.dayName(event.modelData.day)
                    color: view.accent
                    font.bold: true
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: eventRow.implicitHeight + 16
                    radius: 8
                    color: view.theme.colors.surface_alt
                    RowLayout {
                        id: eventRow
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
                        spacing: 12
                        Label { Layout.alignment: Qt.AlignTop; text: event.modelData.time; color: view.theme.colors.muted }
                        Label { Layout.alignment: Qt.AlignTop; visible: event.modelData.kind === "xp"; text: view.eventName(event.modelData.type); font.bold: true }
                        Label { Layout.fillWidth: true; text: event.modelData.text; wrapMode: Text.Wrap; color: event.modelData.kind === "xp" ? view.theme.colors.muted : view.theme.colors.foreground }
                        Label { Layout.alignment: Qt.AlignTop; visible: event.modelData.xp > 0; text: "+" + event.modelData.xp; color: view.accent; font.bold: true }
                    }
                }
            }
        }
    }
    RowLayout {
        anchors.fill: parent
        visible: view.section === "realm"
        spacing: 14
        Card {
            heading: qsTranslate("Spectrum", "Everyone's last 24 hours")
            figure: view.realm.length
            Label { visible: view.realm.length === 0; Layout.fillWidth: true; wrapMode: Text.Wrap; color: view.theme.colors.muted; text: qsTranslate("Spectrum", "The realm is quiet right now.") }
            ListView {
                objectName: "questline-realm"
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                model: view.realm
                delegate: Rectangle {
                    id: deed
                    required property var modelData
                    width: ListView.view.width
                    implicitHeight: deedRow.implicitHeight + 16
                    radius: 8
                    color: view.theme.colors.surface_alt
                    RowLayout {
                        id: deedRow
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
                        spacing: 12
                        Label { Layout.alignment: Qt.AlignTop; text: deed.modelData.time; color: view.theme.colors.muted }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Label { Layout.fillWidth: true; visible: text !== ""; text: deed.modelData.hero; elide: Text.ElideRight; color: view.accent; font.bold: true }
                            Label { Layout.fillWidth: true; text: deed.modelData.text; wrapMode: Text.Wrap }
                        }
                    }
                }
            }
            ShellButton {
                objectName: "questline-realm-refresh"
                enabled: !view.busy
                label: qsTranslate("Spectrum", "Refresh realm")
                fontFamily: view.theme.fontFamily
                fontSize: view.theme.fontSize
                backgroundColor: view.theme.colors.surface_alt
                foregroundColor: view.theme.colors.foreground
                onClicked: view.refresh()
            }
        }
        Card {
            visible: !!view.chapter
            heading: view.chapter ? qsTranslate("Spectrum", view.chapter.title) : ""
            figure: view.snapshot.chapter_completed ? "✓" : view.chapterPercent + "%"
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentHeight: chapterContent.implicitHeight
                ColumnLayout {
                    id: chapterContent
                    width: parent.width
                    spacing: 12
                    Repeater {
                        model: view.chapter ? view.chapter.objectives : []
                        ColumnLayout {
                            id: objective
                            required property var modelData
                            readonly property real current: view.reached[modelData.id] || 0
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Label { Layout.fillWidth: true; text: qsTranslate("Spectrum", objective.modelData.name); elide: Text.ElideRight }
                                Label { text: objective.current + " / " + objective.modelData.target; font.bold: true }
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 5
                                radius: 3
                                color: view.theme.colors.surface_alt
                                Rectangle { width: parent.width * Math.min(1, objective.current / objective.modelData.target); height: parent.height; radius: 3; color: view.accent }
                            }
                        }
                    }
                    Label { Layout.fillWidth: true; text: view.chapter ? view.chapter.call_to_arms : ""; wrapMode: Text.Wrap; color: view.theme.colors.muted }
                    Repeater {
                        model: view.snapshot.chapter_history || []
                        Label {
                            required property var modelData
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            text: "✓ " + qsTranslate("Spectrum", modelData.title) + " · " + view.dayName(modelData.day) + " · " + qsTranslate("Spectrum", "%1 of your actions").arg(modelData.contribution)
                        }
                    }
                }
            }
        }
    }
}
