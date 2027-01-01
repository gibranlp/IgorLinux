import QtQuick
import QtQuick.Layouts

GridLayout {
    id: view
    required property var theme
    required property color accent
    required property string campaignId
    property var milestones: []
    property var templates: []
    property var progress: ({})
    property bool canEdit: false
    property bool busy: false
    property string deletingId: ""
    readonly property var ownMilestones: milestones.filter(item => item.project_id === campaignId)
    readonly property var available: canEdit ? templates.filter(item => !ownMilestones.some(own => own.template_id === item.id)) : []
    signal actionRequested(var payload)
    columns: width >= 760 ? 2 : 1
    columnSpacing: 14
    rowSpacing: 10
    onCampaignIdChanged: deletingId = ""

    function requirements(item): var {
        const template = templates.find(candidate => candidate.id === item.template_id);
        // Los hitos hechos a mano en versiones viejas siempre piden lo mismo.
        return template ? template.requirements : item.template_id ? [] : [{kind:"age_days", target:3}, {kind:"tasks", target:3}, {kind:"chronicles", target:1}];
    }
    function reached(requirement): real { return progress[requirement.kind] || 0; }
    function ready(item): bool { return requirements(item).every(requirement => reached(requirement) >= requirement.target); }
    function requirementName(kind): string {
        return ({age_days: qsTranslate("Spectrum", "Days since it began"), tasks: qsTranslate("Spectrum", "Finished tasks"),
            scrolls: qsTranslate("Spectrum", "Scrolls"), chronicles: qsTranslate("Spectrum", "Chronicles"),
            active_days: qsTranslate("Spectrum", "Active days"), total_tasks: qsTranslate("Spectrum", "Finished tasks, all campaigns"),
            streak: qsTranslate("Spectrum", "Day streak"), focus_sessions: qsTranslate("Spectrum", "Focus sessions"),
            daily_adventures: qsTranslate("Spectrum", "Daily adventures")})[kind] || kind;
    }
    function tierName(tier): string {
        return tier === 3 ? qsTranslate("Spectrum", "Legendary") : tier === 2 ? qsTranslate("Spectrum", "Veteran") : tier === 1 ? qsTranslate("Spectrum", "Initiate") : "";
    }
    component Label: Text {
        textFormat: Text.PlainText
        color: view.theme.colors.foreground
        font { family: view.theme.fontFamily; pixelSize: view.theme.fontSize }
    }
    component ActionButton: ShellButton {
        property bool main: false
        fontFamily: view.theme.fontFamily
        fontSize: view.theme.fontSize
        backgroundColor: main ? view.accent : view.theme.colors.background
        foregroundColor: main ? view.theme.colors.background : view.theme.colors.foreground
    }
    component Column: Rectangle {
        default property alias content: holder.data
        property string heading: ""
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
            Label { text: parent.parent.heading; font.bold: true }
        }
    }
    component Heading: RowLayout {
        property var item: ({})
        Layout.fillWidth: true
        spacing: 10
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Label { Layout.fillWidth: true; text: qsTranslate("Spectrum", parent.parent.item.name || ""); font.bold: true; font.pixelSize: view.theme.fontSize + 1; elide: Text.ElideRight }
            Label { visible: text !== ""; text: view.tierName(parent.parent.item.tier); color: view.theme.colors.muted }
        }
        Label { text: "+" + (parent.item.xp_reward || 0) + " XP"; color: view.accent; font.bold: true; font.pixelSize: view.theme.fontSize + 5 }
    }

    Column {
        heading: qsTranslate("Spectrum", "In this campaign")
        ListView {
            id: ownList
            objectName: "questline-milestone-list"
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            boundsBehavior: Flickable.StopAtBounds
            model: view.ownMilestones
            Label {
                width: parent.width
                visible: ownList.count === 0
                wrapMode: Text.Wrap
                color: view.theme.colors.muted
                text: view.canEdit ? qsTranslate("Spectrum", "No milestones yet. Choose one to work toward and earn extra XP.") : qsTranslate("Spectrum", "No milestones yet.")
            }
            delegate: Rectangle {
                id: card
                required property var modelData
                readonly property bool asking: view.deletingId === modelData.id
                objectName: "questline-milestone-" + modelData.id
                width: ListView.view.width
                implicitHeight: cardContent.implicitHeight + 24
                radius: 12
                color: view.theme.colors.surface_alt
                ColumnLayout {
                    id: cardContent
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                    spacing: 8
                    Heading { item: card.modelData }
                    GridLayout {
                        Layout.fillWidth: true
                        visible: !card.modelData.completed
                        columns: width >= 380 ? 2 : 1
                        columnSpacing: 16
                        rowSpacing: 8
                        Repeater {
                            model: card.modelData.completed ? [] : view.requirements(card.modelData)
                            ColumnLayout {
                                id: requirement
                                required property var modelData
                                readonly property real current: view.reached(modelData)
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Label { Layout.fillWidth: true; text: view.requirementName(requirement.modelData.kind); elide: Text.ElideRight }
                                    Label {
                                        text: requirement.current >= requirement.modelData.target ? "✓" : requirement.current + " / " + requirement.modelData.target
                                        font.bold: true
                                        color: requirement.current >= requirement.modelData.target ? view.accent : view.theme.colors.foreground
                                    }
                                }
                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 5
                                    radius: 3
                                    color: view.theme.colors.background
                                    Rectangle { width: parent.width * Math.min(1, requirement.current / requirement.modelData.target); height: parent.height; radius: 3; color: view.accent }
                                }
                            }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            color: card.asking ? view.theme.colors.foreground : view.accent
                            text: card.asking ? (card.modelData.completed ? qsTranslate("Spectrum", "Delete it? You keep the XP.") : qsTranslate("Spectrum", "Delete this milestone?"))
                                : card.modelData.completed ? "✓ " + qsTranslate("Spectrum", "Achieved") : ""
                        }
                        ActionButton {
                            objectName: "questline-milestone-claim-" + card.modelData.id
                            visible: view.canEdit && !card.asking && !card.modelData.completed && view.ready(card.modelData)
                            enabled: !view.busy
                            main: true
                            label: qsTranslate("Spectrum", "Claim reward")
                            onClicked: view.actionRequested({action:"complete_milestone", id:card.modelData.id})
                        }
                        ActionButton {
                            objectName: "questline-milestone-confirm-" + card.modelData.id
                            visible: card.asking
                            enabled: !view.busy
                            main: true
                            label: qsTranslate("Spectrum", "Delete")
                            onClicked: view.actionRequested({action:"delete_milestone", id:card.modelData.id})
                        }
                        ActionButton {
                            objectName: "questline-milestone-delete-" + card.modelData.id
                            visible: view.canEdit
                            label: card.asking ? qsTranslate("Spectrum", "Cancel") : qsTranslate("Spectrum", "Delete")
                            onClicked: view.deletingId = card.asking ? "" : card.modelData.id
                        }
                    }
                }
            }
        }
    }
    Column {
        visible: view.available.length > 0
        heading: qsTranslate("Spectrum", "Choose a milestone")
        ListView {
            objectName: "questline-milestone-templates"
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            boundsBehavior: Flickable.StopAtBounds
            model: view.available
            delegate: Rectangle {
                id: choice
                required property var modelData
                width: ListView.view.width
                implicitHeight: choiceContent.implicitHeight + 24
                radius: 12
                color: view.theme.colors.surface_alt
                ColumnLayout {
                    id: choiceContent
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                    spacing: 8
                    Heading { item: choice.modelData }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Label {
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            color: view.theme.colors.muted
                            text: choice.modelData.requirements.map(item => view.requirementName(item.kind) + ": " + item.target).join("  ·  ")
                        }
                        ActionButton {
                            objectName: "questline-milestone-add-" + choice.modelData.id
                            enabled: !view.busy
                            label: qsTranslate("Spectrum", "Add")
                            onClicked: view.actionRequested({action:"add_milestone", project_id:view.campaignId, template_id:choice.modelData.id})
                        }
                    }
                }
            }
        }
    }
}
