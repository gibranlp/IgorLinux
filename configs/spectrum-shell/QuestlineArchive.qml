import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: archive

    required property var theme
    required property color accent
    required property var snapshot

    readonly property string profileKey: snapshot.profile_key || ""
    property string section: "lore"
    property string selectedId: ""
    readonly property bool timeline: section === "history" || section === "realm"
    readonly property var items: timeline ? [] : (section === "lore" ? snapshot.story || [] : []).concat(snapshot[section] || [])
    property bool busy: false
    signal actionRequested(var payload)
    readonly property var selected: items.find(item => item.id === selectedId) || items[0] || null

    onProfileKeyChanged: {
        section = "lore";
        selectedId = "";
    }
    onSelectedIdChanged: {
        if (detail.contentItem) detail.contentItem.contentY = 0;
    }
    onSectionChanged: {
        entries.positionViewAtBeginning();
        if (detail.contentItem) detail.contentItem.contentY = 0;
    }

    function subtitle(item): string {
        if (section === "class_quests")
            return qsTranslate("Spectrum", "Level %1").arg(item.unlock_level) + " · "
                + (item.status === "Completed" ? qsTranslate("Spectrum", "Completed") : item.progress + "/" + item.target);
        if (section === "achievements") return (item.unlocked_at || "").slice(0, 10);
        return ({
            Story: qsTranslate("Spectrum", "The story"),
            Class: qsTranslate("Spectrum", "Class Stories"),
            World: qsTranslate("Spectrum", "World History"),
            Achievement: qsTranslate("Spectrum", "Achievement Lore"),
            Memory: qsTranslate("Spectrum", "Memory Fragments")
        })[item.category] || item.category || "";
    }

    spacing: 10

    Flow {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: [
                { key: "lore", label: qsTranslate("Spectrum", "Unlocked lore") },
                { key: "class_quests", label: qsTranslate("Spectrum", "Class Quests") },
                { key: "achievements", label: qsTranslate("Spectrum", "Achievements") }
            ].concat(archive.snapshot.chapter ? [
                { key: "history", label: qsTranslate("Spectrum", "Your history") },
                { key: "realm", label: qsTranslate("Spectrum", "Realm") }
            ] : [])
            ShellButton {
                required property var modelData
                objectName: "questline-archive-section-" + modelData.key
                label: modelData.label
                fontFamily: archive.theme.fontFamily
                fontSize: archive.theme.fontSize
                backgroundColor: archive.section === modelData.key ? archive.accent : archive.theme.colors.surface_alt
                foregroundColor: archive.section === modelData.key ? archive.theme.colors.background : archive.theme.colors.foreground
                onClicked: {
                    archive.selectedId = "";
                    archive.section = modelData.key;
                }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: !archive.selected && !archive.timeline
        text: archive.section === "achievements" ? qsTranslate("Spectrum", "No achievements unlocked yet.")
            : qsTranslate("Spectrum", "Nothing unlocked yet.")
        wrapMode: Text.Wrap
        color: archive.theme.colors.muted
        font { family: archive.theme.fontFamily; pixelSize: archive.theme.fontSize }
    }

    QuestlineHistory {
        objectName: "questline-history-page"
        visible: archive.timeline
        Layout.fillWidth: true
        Layout.fillHeight: true
        theme: archive.theme
        accent: archive.accent
        section: archive.section
        snapshot: archive.snapshot
        busy: archive.busy
        onActionRequested: payload => archive.actionRequested(payload)
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !!archive.selected
        spacing: 14

        Rectangle {
            Layout.preferredWidth: 230
            Layout.minimumWidth: 150
            Layout.fillHeight: true
            radius: 16
            color: archive.theme.colors.background

            ListView {
                id: entries
                objectName: "questline-archive-items"
                anchors { fill: parent; margins: 10 }
                clip: true
                spacing: 6
                model: archive.items
                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width
                    implicitHeight: itemLabels.implicitHeight + 18
                    height: implicitHeight
                    radius: 10
                    color: archive.theme.colors.surface_alt
                    border.color: archive.accent
                    border.width: archive.selected && archive.selected.id === modelData.id ? 1 : 0

                    ColumnLayout {
                        id: itemLabels
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 9 }
                        spacing: 3
                        Text {
                            Layout.fillWidth: true
                            text: parent.parent.modelData.title
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: archive.theme.colors.foreground
                            font { family: archive.theme.fontFamily; pixelSize: archive.theme.fontSize; bold: true }
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: archive.subtitle(parent.parent.modelData)
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: archive.theme.colors.muted
                            font { family: archive.theme.fontFamily; pixelSize: archive.theme.fontSize - 1 }
                        }
                    }
                    KeyboardAction {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onActivated: archive.selectedId = parent.modelData.id
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 16
            color: archive.theme.colors.background

            ThinScrollView {
                id: detail
                anchors { fill: parent; margins: 14 }
                clip: true
                contentWidth: availableWidth
                thumbColor: archive.theme.colors.muted
                ColumnLayout {
                    width: detail.availableWidth
                    spacing: 10

                    Text {
                        Layout.fillWidth: true
                        objectName: "questline-archive-title"
                        text: archive.selected ? archive.selected.title : ""
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        color: archive.accent
                        font { family: archive.theme.fontFamily; pixelSize: archive.theme.fontSize + 4; bold: true }
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: archive.selected ? archive.subtitle(archive.selected) : ""
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        color: archive.theme.colors.muted
                        font { family: archive.theme.fontFamily; pixelSize: archive.theme.fontSize }
                    }
                    Text {
                        Layout.fillWidth: true
                        objectName: "questline-archive-description"
                        visible: text.length > 0
                        text: archive.selected ? archive.selected.description || "" : ""
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        color: archive.theme.colors.foreground
                        font { family: archive.theme.fontFamily; pixelSize: archive.theme.fontSize }
                    }
                }
            }
        }
    }
}
