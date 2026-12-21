import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: archive

    required property var theme
    required property color accent
    required property var snapshot
    required property bool fellowship
    signal campaignChosen(string id, string tab)
    signal fellowshipRequested(string id)
    signal syncRequested()

    readonly property string profileKey: snapshot.profile_key || ""
    property string section: "lore"
    property string selectedId: ""
    readonly property var items: snapshot[fellowship ? "shared_projects" : section] || []
    readonly property var selected: items.find(item => item.id === selectedId) || items[0] || null

    onProfileKeyChanged: {
        section = "lore";
        selectedId = "";
    }
    onFellowshipChanged: selectedId = ""
    onSelectedIdChanged: {
        if (detail.contentItem) detail.contentItem.contentY = 0;
    }
    onSectionChanged: {
        entries.positionViewAtBeginning();
        if (detail.contentItem) detail.contentItem.contentY = 0;
    }

    function subtitle(item): string {
        if (fellowship) {
            const owner = item.owner_username ? qsTranslate("Spectrum", "Owner: %1").arg(item.owner_username) : "";
            const status = item.archived ? qsTranslate("Spectrum", "Archived")
                : item.completed ? qsTranslate("Spectrum", "Completed") : "";
            return [owner, status].filter(Boolean).join(" · ");
        }
        if (section === "class_quests")
            return qsTranslate("Spectrum", "Level %1").arg(item.unlock_level) + " · "
                + (item.status === "Completed" ? qsTranslate("Spectrum", "Completed") : item.progress + "/" + item.target);
        if (section === "achievements") return (item.unlocked_at || "").slice(0, 10);
        return ({
            Class: qsTranslate("Spectrum", "Class Stories"),
            World: qsTranslate("Spectrum", "World History"),
            Achievement: qsTranslate("Spectrum", "Achievement Lore"),
            Memory: qsTranslate("Spectrum", "Memory Fragments")
        })[item.category] || item.category || "";
    }

    spacing: 10

    Flow {
        Layout.fillWidth: true
        visible: archive.fellowship
        spacing: 6
        ShellButton {
            objectName: "questline-fellowship-open"
            label: qsTranslate("Spectrum", "Open Fellowship in Questline")
            enabled: !!archive.snapshot.installed
            fontFamily: archive.theme.fontFamily
            fontSize: archive.theme.fontSize
            backgroundColor: archive.accent
            foregroundColor: archive.theme.colors.background
            onClicked: archive.fellowshipRequested("")
        }
        ShellButton {
            objectName: "questline-fellowship-sync"
            label: qsTranslate("Spectrum", "Sync status")
            fontFamily: archive.theme.fontFamily
            fontSize: archive.theme.fontSize
            backgroundColor: archive.theme.colors.surface_alt
            foregroundColor: archive.theme.colors.foreground
            onClicked: archive.syncRequested()
        }
    }

    Text {
        Layout.fillWidth: true
        visible: archive.fellowship && archive.snapshot.fellowship_pending_invites > 0
        objectName: "questline-fellowship-invitations"
        text: qsTranslate("Spectrum", "Pending invitations: %1").arg(archive.snapshot.fellowship_pending_invites || 0)
        color: archive.accent
        font { family: archive.theme.fontFamily; pixelSize: archive.theme.fontSize }
    }

    Flow {
        Layout.fillWidth: true
        visible: !archive.fellowship
        spacing: 6
        Repeater {
            model: [
                { key: "lore", label: qsTranslate("Spectrum", "Unlocked lore") },
                { key: "class_quests", label: qsTranslate("Spectrum", "Class Quests") },
                { key: "achievements", label: qsTranslate("Spectrum", "Achievements") }
            ]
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
        visible: !archive.selected
        text: archive.fellowship ? qsTranslate("Spectrum", "No shared campaigns yet.")
            : archive.section === "achievements" ? qsTranslate("Spectrum", "No achievements unlocked yet.")
            : qsTranslate("Spectrum", "Nothing unlocked yet.")
        wrapMode: Text.Wrap
        color: archive.theme.colors.muted
        font { family: archive.theme.fontFamily; pixelSize: archive.theme.fontSize }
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
                    Text {
                        Layout.fillWidth: true
                        visible: archive.fellowship && !!archive.selected
                        objectName: "questline-fellowship-summary"
                        text: !visible ? "" : [
                            archive.selected.role ? qsTranslate("Spectrum", "Your role: %1").arg(archive.selected.role) : "",
                            qsTranslate("Spectrum", "Open quests: %1").arg(archive.selected.open_tasks || 0),
                            qsTranslate("Spectrum", "Completed quests: %1").arg(archive.selected.completed_tasks || 0),
                            qsTranslate("Spectrum", "Scrolls: %1").arg(archive.selected.scroll_count || 0)
                        ].filter(Boolean).join(" · ")
                        wrapMode: Text.Wrap
                        color: archive.theme.colors.muted
                        font { family: archive.theme.fontFamily; pixelSize: archive.theme.fontSize }
                    }
                    Flow {
                        Layout.fillWidth: true
                        visible: archive.fellowship && !!archive.selected
                        spacing: 6
                        Repeater {
                            model: [
                                { tab: "Tasks", key: "tasks", label: qsTranslate("Spectrum", "View tasks") },
                                { tab: "Scrolls", key: "scrolls", label: qsTranslate("Spectrum", "View scrolls") }
                            ]
                            ShellButton {
                                required property var modelData
                                objectName: "questline-fellowship-" + modelData.key
                                label: modelData.label
                                fontFamily: archive.theme.fontFamily
                                fontSize: archive.theme.fontSize
                                backgroundColor: archive.theme.colors.surface_alt
                                foregroundColor: archive.theme.colors.foreground
                                onClicked: archive.campaignChosen(archive.selected.id, modelData.tab)
                            }
                        }
                        ShellButton {
                            objectName: "questline-fellowship-open-campaign"
                            visible: !!archive.selected && !archive.selected.archived && !archive.selected.completed
                                && !!archive.snapshot.fellowship_launch_available
                            label: qsTranslate("Spectrum", "Open campaign in Questline")
                            fontFamily: archive.theme.fontFamily
                            fontSize: archive.theme.fontSize
                            backgroundColor: archive.accent
                            foregroundColor: archive.theme.colors.background
                            onClicked: archive.fellowshipRequested(archive.selected.id)
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: archive.fellowship && !!archive.selected
                        text: qsTranslate("Spectrum", "Members")
                        color: archive.theme.colors.foreground
                        font { family: archive.theme.fontFamily; pixelSize: archive.theme.fontSize; bold: true }
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: archive.fellowship && !!archive.selected && memberRows.count === 0
                        text: qsTranslate("Spectrum", "No members listed yet.")
                        color: archive.theme.colors.muted
                        font { family: archive.theme.fontFamily; pixelSize: archive.theme.fontSize }
                    }
                    Repeater {
                        id: memberRows
                        model: archive.fellowship && archive.selected ? archive.selected.members : []
                        Text {
                            required property var modelData
                            Layout.fillWidth: true
                            objectName: "questline-fellowship-member"
                            text: modelData.name + (modelData.role ? " · " + modelData.role : "")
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
}
