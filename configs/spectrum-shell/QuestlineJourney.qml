import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

Item {
    id: journey
    required property var theme
    required property color accent
    // "today", "reflections" u "honors"
    required property string section
    property var snapshot: ({})
    property bool busy: false
    property string reflectionId: ""
    readonly property var adventures: snapshot.daily_adventures || []
    readonly property int adventuresDone: adventures.filter(item => item.completed).length
    readonly property var reflections: snapshot.reflections || []
    readonly property var todaysReflection: reflections.find(item => item.id === snapshot.today) || null
    readonly property var reflection: reflections.find(item => item.id === reflectionId) || reflections[0] || null
    readonly property var titles: snapshot.titles || []
    readonly property var relics: snapshot.relics || []
    signal actionRequested(var payload)

    function finished(action): void {
        if (action !== "write_reflection") return;
        wellField.clear();
        improveField.clear();
    }
    function day(text): string {
        const parts = text.split("-").map(Number);
        return parts.length === 3 ? new Date(parts[0], parts[1] - 1, parts[2]).toLocaleDateString(Qt.locale(), Locale.LongFormat) : text;
    }
    component Label: Text {
        textFormat: Text.PlainText
        color: journey.theme.colors.foreground
        font { family: journey.theme.fontFamily; pixelSize: journey.theme.fontSize }
    }
    component ActionButton: ShellButton {
        property bool main: false
        fontFamily: journey.theme.fontFamily
        fontSize: journey.theme.fontSize
        backgroundColor: main ? journey.accent : journey.theme.colors.background
        foregroundColor: main ? journey.theme.colors.background : journey.theme.colors.foreground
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
        color: journey.theme.colors.background
        ColumnLayout {
            id: holder
            anchors { fill: parent; margins: 14 }
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                Label { Layout.fillWidth: true; text: parent.parent.parent.heading; font.bold: true; elide: Text.ElideRight }
                Label { text: parent.parent.parent.figure; color: journey.accent; font.bold: true; font.pixelSize: journey.theme.fontSize + 7 }
            }
        }
    }
    component Rows: ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 8
        boundsBehavior: Flickable.StopAtBounds
    }
    component Answer: Controls.ScrollView {
        id: answer
        property alias field: area
        property alias placeholder: area.placeholderText
        Layout.fillWidth: true
        Layout.fillHeight: true
        function clear(): void { area.clear(); }
        background: Rectangle { radius: 8; color: journey.theme.colors.surface_alt; border { width: area.activeFocus ? 1 : 0; color: journey.accent } }
        Controls.TextArea {
            id: area
            padding: 10
            wrapMode: TextEdit.Wrap
            textFormat: TextEdit.PlainText
            color: journey.theme.colors.foreground
            placeholderTextColor: journey.theme.colors.muted
            selectionColor: journey.accent
            selectedTextColor: journey.theme.colors.background
            font { family: journey.theme.fontFamily; pixelSize: journey.theme.fontSize }
            background: null
            KeyNavigation.priority: KeyNavigation.BeforeItem
            KeyNavigation.tab: answer.KeyNavigation.tab
        }
    }
    component Entry: Flickable {
        property var item: null
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentHeight: entryText.implicitHeight
        ColumnLayout {
            id: entryText
            width: parent.width
            spacing: 6
            Repeater {
                model: parent.parent.parent.item ? [
                    {title: qsTranslate("Spectrum", "What went well"), body: parent.parent.parent.item.what_went_well},
                    {title: qsTranslate("Spectrum", "What could improve"), body: parent.parent.parent.item.what_can_improve}
                ].filter(part => part.body) : []
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.bottomMargin: 10
                    spacing: 4
                    Label { Layout.fillWidth: true; text: modelData.title; color: journey.accent; font.bold: true }
                    Label { Layout.fillWidth: true; text: modelData.body; wrapMode: Text.Wrap }
                }
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        visible: journey.section === "today"
        spacing: 14
        Card {
            heading: qsTranslate("Spectrum", "Today's adventures")
            figure: journey.adventuresDone + " / " + journey.adventures.length
            Label {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: journey.theme.colors.muted
                text: journey.adventures.length ? qsTranslate("Spectrum", "+75 XP each, +150 more for finishing them all") : qsTranslate("Spectrum", "Today's adventures will appear here shortly.")
            }
            Rows {
                objectName: "questline-adventures"
                model: journey.adventures
                delegate: Rectangle {
                    id: adventure
                    required property var modelData
                    width: ListView.view.width
                    implicitHeight: adventureText.implicitHeight + 20
                    radius: 10
                    color: journey.theme.colors.surface_alt
                    ColumnLayout {
                        id: adventureText
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                        spacing: 6
                        RowLayout {
                            Layout.fillWidth: true
                            Label { Layout.fillWidth: true; text: qsTranslate("Spectrum", adventure.modelData.title); elide: Text.ElideRight; font.bold: true; color: adventure.modelData.completed ? journey.theme.colors.muted : journey.theme.colors.foreground }
                            Label { text: adventure.modelData.completed ? "✓" : adventure.modelData.current_count + " / " + adventure.modelData.target_count; font.bold: true; color: journey.accent }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 5
                            radius: 3
                            color: journey.theme.colors.background
                            Rectangle { width: parent.width * (adventure.modelData.completed ? 1 : Math.min(1, adventure.modelData.current_count / Math.max(1, adventure.modelData.target_count))); height: parent.height; radius: 3; color: journey.accent }
                        }
                    }
                }
            }
        }
        Card {
            heading: qsTranslate("Spectrum", "Today's reflection")
            figure: journey.todaysReflection ? "✓" : "+25 XP"
            Entry { objectName: "questline-todays-reflection"; visible: !!journey.todaysReflection; item: journey.todaysReflection }
            Answer { id: wellField; visible: !journey.todaysReflection; field.objectName: "questline-reflection-well"; placeholder: qsTranslate("Spectrum", "What went well today?"); KeyNavigation.tab: improveField.field }
            Answer { id: improveField; visible: !journey.todaysReflection; field.objectName: "questline-reflection-improve"; placeholder: qsTranslate("Spectrum", "What could improve?"); KeyNavigation.tab: saveReflection }
            ActionButton {
                id: saveReflection
                objectName: "questline-reflection-save"
                visible: !journey.todaysReflection
                enabled: !journey.busy && (wellField.field.text.trim() + improveField.field.text.trim()).length > 0 && wellField.field.length <= 2000 && improveField.field.length <= 2000
                backgroundColor: journey.accent
                foregroundColor: journey.theme.colors.background
                label: qsTranslate("Spectrum", "Save reflection")
                onClicked: journey.actionRequested({action:"write_reflection", what_went_well:wellField.field.text.trim(), what_can_improve:improveField.field.text.trim()})
            }
        }
    }
    RowLayout {
        anchors.fill: parent
        visible: journey.section === "reflections"
        spacing: 14
        Card {
            Layout.preferredWidth: 2
            heading: qsTranslate("Spectrum", "Reflections")
            figure: journey.reflections.length
            Label { visible: journey.reflections.length === 0; Layout.fillWidth: true; wrapMode: Text.Wrap; color: journey.theme.colors.muted; text: qsTranslate("Spectrum", "No reflections yet. Write today's in Today.") }
            Rows {
                objectName: "questline-reflections"
                model: journey.reflections
                delegate: ShellButton {
                    required property var modelData
                    objectName: "questline-reflection-" + modelData.id
                    width: ListView.view.width
                    label: journey.day(modelData.id)
                    fontFamily: journey.theme.fontFamily
                    fontSize: journey.theme.fontSize
                    backgroundColor: journey.reflection && journey.reflection.id === modelData.id ? journey.accent : journey.theme.colors.surface_alt
                    foregroundColor: journey.reflection && journey.reflection.id === modelData.id ? journey.theme.colors.background : journey.theme.colors.foreground
                    onClicked: journey.reflectionId = modelData.id
                }
            }
        }
        Card {
            Layout.preferredWidth: 3
            heading: journey.reflection ? journey.day(journey.reflection.id) : ""
            Entry { objectName: "questline-reflection-text"; item: journey.reflection }
        }
    }
    RowLayout {
        anchors.fill: parent
        visible: journey.section === "honors"
        spacing: 14
        Repeater {
            model: [
                {kind: "title", heading: qsTranslate("Spectrum", "Titles"), items: journey.titles},
                {kind: "relic", heading: qsTranslate("Spectrum", "Relics"), items: journey.relics}
            ]
            Card {
                id: honors
                required property var modelData
                heading: modelData.heading
                figure: modelData.items.filter(item => item.unlocked).length + " / " + modelData.items.length
                Rows {
                    objectName: "questline-" + honors.modelData.kind + "s"
                    model: honors.modelData.items
                    delegate: Rectangle {
                        id: honor
                        required property var modelData
                        width: ListView.view.width
                        implicitHeight: honorText.implicitHeight + 20
                        radius: 10
                        color: journey.theme.colors.surface_alt
                        RowLayout {
                            id: honorText
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                            spacing: 10
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3
                                Label { Layout.fillWidth: true; wrapMode: Text.Wrap; font.bold: true; text: qsTranslate("Spectrum", honor.modelData.name); color: honor.modelData.unlocked ? journey.accent : journey.theme.colors.muted }
                                Label { Layout.fillWidth: true; wrapMode: Text.Wrap; text: qsTranslate("Spectrum", honor.modelData.description); color: honor.modelData.unlocked ? journey.theme.colors.foreground : journey.theme.colors.muted }
                            }
                            ActionButton {
                                objectName: "questline-wear-" + honor.modelData.id
                                visible: honors.modelData.kind === "title" && !!honor.modelData.unlocked
                                enabled: !journey.busy
                                main: !!honor.modelData.equipped
                                label: honor.modelData.equipped ? qsTranslate("Spectrum", "Wearing") : qsTranslate("Spectrum", "Wear")
                                onClicked: journey.actionRequested({action:"equip_title", id:honor.modelData.equipped ? "" : honor.modelData.id})
                            }
                        }
                    }
                }
            }
        }
    }
}
