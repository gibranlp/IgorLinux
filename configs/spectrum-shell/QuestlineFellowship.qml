import QtQuick
import QtQuick.Layouts
import Quickshell

ColumnLayout {
    id: fellowship
    required property var theme
    required property color accent
    required property var snapshot
    property bool busy: false
    property string selectedId: ""
    property string removing: ""
    property bool copied: false
    readonly property var projects: snapshot.shared_projects || []
    readonly property var invitations: snapshot.fellowship_invitations || []
    readonly property var selected: projects.find(item => item.id === selectedId) || projects[0] || null
    readonly property bool owner: !!selected && selected.role === "Owner"
    readonly property bool open: !!selected && !selected.archived && !selected.completed
    property string section: "team"
    signal taskChosen(var task)
    signal campaignChosen(string id, string tab)
    signal inviteRequested(string id)
    signal syncRequested()
    signal actionRequested(var payload)
    onSelectedIdChanged: removing = ""
    function finished(action): void {
        if (action === "remove_member") removing = "";
        chat.finished(action);
    }
    spacing: 10

    function roleName(role): string {
        return role === "Owner" ? qsTranslate("Spectrum", "Owner") : qsTranslate("Spectrum", role);
    }
    function subtitle(item): string {
        return [item.owner_username ? qsTranslate("Spectrum", "Owner: %1").arg(item.owner_username) : "",
            item.archived ? qsTranslate("Spectrum", "Archived") : item.completed ? qsTranslate("Spectrum", "Completed") : ""].filter(Boolean).join(" · ");
    }
    component ActionButton: ShellButton {
        property bool main: false
        fontFamily: fellowship.theme.fontFamily
        fontSize: fellowship.theme.fontSize
        backgroundColor: main ? fellowship.accent : fellowship.theme.colors.surface_alt
        foregroundColor: main ? fellowship.theme.colors.background : fellowship.theme.colors.foreground
    }
    component Label: Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: fellowship.theme.colors.foreground
        font { family: fellowship.theme.fontFamily; pixelSize: fellowship.theme.fontSize }
    }

    Flow {
        Layout.fillWidth: true
        visible: fellowship.section === "team"
        spacing: 6
        ActionButton {
            objectName: "questline-fellowship-copy-key"
            visible: !!fellowship.snapshot.companion_key
            label: fellowship.copied ? qsTranslate("Spectrum", "Copied") : qsTranslate("Spectrum", "Copy my Companion Key")
            onClicked: {
                Quickshell.clipboardText = fellowship.snapshot.companion_key;
                fellowship.copied = true;
                copiedTimer.restart();
            }
            Timer { id: copiedTimer; interval: 1800; onTriggered: fellowship.copied = false }
        }
        ActionButton {
            objectName: "questline-fellowship-refresh"
            visible: !!fellowship.snapshot.fellowship_management
            enabled: !fellowship.busy
            label: qsTranslate("Spectrum", "Check for invitations")
            onClicked: fellowship.actionRequested({action:"refresh_fellowship"})
        }
        ActionButton {
            objectName: "questline-fellowship-sync"
            label: qsTranslate("Spectrum", "Sync status")
            onClicked: fellowship.syncRequested()
        }
    }

    ListView {
        objectName: "questline-fellowship-invitations"
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 116)
        visible: count > 0
        clip: true
        spacing: 6
        model: fellowship.invitations
        delegate: Rectangle {
            id: invitation
            required property var modelData
            width: ListView.view.width
            height: invitationRow.implicitHeight + 20
            radius: 12
            color: fellowship.theme.colors.background
            border { width: 1; color: fellowship.accent }
            RowLayout {
                id: invitationRow
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
                Label {
                    text: qsTranslate("Spectrum", "%1 invites you to ‘%2’ as %3").arg(invitation.modelData.inviter)
                        .arg(invitation.modelData.title).arg(fellowship.roleName(invitation.modelData.role))
                }
                ActionButton {
                    objectName: "questline-invitation-decline-" + invitation.modelData.id
                    visible: !!fellowship.snapshot.fellowship_management
                    enabled: !fellowship.busy
                    label: qsTranslate("Spectrum", "Decline")
                    onClicked: fellowship.actionRequested({action:"decline_invitation", invitation_id:invitation.modelData.id})
                }
                ActionButton {
                    objectName: "questline-invitation-accept-" + invitation.modelData.id
                    visible: !!fellowship.snapshot.fellowship_management
                    enabled: !fellowship.busy
                    main: true
                    label: fellowship.busy ? qsTranslate("Spectrum", "Working…") : qsTranslate("Spectrum", "Accept")
                    onClicked: fellowship.actionRequested({action:"accept_invitation", invitation_id:invitation.modelData.id})
                }
            }
        }
    }

    Label {
        Layout.fillHeight: true
        visible: !fellowship.selected
        text: qsTranslate("Spectrum", "No shared campaigns yet. Share one from Overview, or give your Companion Key to someone who wants to invite you.")
        color: fellowship.theme.colors.muted
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !!fellowship.selected
        spacing: 14
        Rectangle {
            Layout.preferredWidth: 230
            Layout.minimumWidth: 150
            Layout.fillHeight: true
            radius: 16
            color: fellowship.theme.colors.background
            ListView {
                objectName: "questline-fellowship-campaigns"
                anchors { fill: parent; margins: 10 }
                clip: true
                spacing: 6
                model: fellowship.projects
                delegate: Rectangle {
                    id: campaign
                    required property var modelData
                    width: ListView.view.width
                    height: campaignLabels.implicitHeight + 18
                    radius: 10
                    color: fellowship.theme.colors.surface_alt
                    border.color: fellowship.accent
                    border.width: fellowship.selected && fellowship.selected.id === modelData.id ? 1 : 0
                    ColumnLayout {
                        id: campaignLabels
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 9 }
                        spacing: 3
                        Label { text: campaign.modelData.title; wrapMode: Text.NoWrap; elide: Text.ElideRight; font.bold: true }
                        Label { text: fellowship.subtitle(campaign.modelData); visible: !!text; wrapMode: Text.NoWrap; elide: Text.ElideRight; color: fellowship.theme.colors.muted }
                    }
                    KeyboardAction {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onActivated: fellowship.selectedId = campaign.modelData.id
                    }
                }
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 16
            color: fellowship.theme.colors.background
            Flow {
                id: sections
                visible: !!fellowship.snapshot.fellowship_chat
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                height: visible ? implicitHeight : 0
                spacing: 6
                Repeater {
                    model: [{key:"team", label:qsTranslate("Spectrum", "Team")}, {key:"chat", label:qsTranslate("Spectrum", "Chat")}, {key:"summary", label:qsTranslate("Spectrum", "Summary")}]
                    ActionButton {
                        required property var modelData
                        objectName: "questline-fellowship-section-" + modelData.key
                        main: fellowship.section === modelData.key
                        label: modelData.label
                        onClicked: fellowship.section = modelData.key
                    }
                }
            }
            QuestlineChat {
                id: chat
                objectName: "questline-chat"
                visible: fellowship.section === "chat"
                anchors { left: parent.left; right: parent.right; top: sections.bottom; bottom: parent.bottom; margins: 14; topMargin: 10 }
                theme: fellowship.theme
                accent: fellowship.accent
                campaignId: fellowship.selected ? fellowship.selected.id : ""
                messages: (fellowship.snapshot.messages || {})[campaignId] || []
                members: fellowship.selected ? fellowship.selected.members.filter(item => !item.me) : []
                reactions: fellowship.snapshot.reactions || []
                myName: fellowship.snapshot.hero ? fellowship.snapshot.hero.username || "" : ""
                canWrite: fellowship.open && !!fellowship.selected.role
                canReact: canWrite && fellowship.selected.role !== "Observer"
                busy: fellowship.busy
                onActionRequested: payload => fellowship.actionRequested(payload)
            }
            QuestlineBriefing {
                objectName: "questline-briefing"
                visible: fellowship.section === "summary"
                anchors { left: parent.left; right: parent.right; top: sections.bottom; bottom: parent.bottom; margins: 14; topMargin: 10 }
                theme: fellowship.theme
                accent: fellowship.accent
                campaignId: fellowship.selected ? fellowship.selected.id : ""
                tasks: fellowship.snapshot.search_tasks || []
                details: fellowship.snapshot.shared_task_details || ({})
                blockers: fellowship.snapshot.task_blockers || ({})
                members: fellowship.selected ? fellowship.selected.members : []
                onTaskChosen: task => fellowship.taskChosen(task)
            }
            ThinScrollView {
                id: detail
                visible: fellowship.section === "team"
                anchors { left: parent.left; right: parent.right; top: sections.visible ? sections.bottom : parent.top; bottom: parent.bottom; margins: 14; topMargin: sections.visible ? 10 : 14 }
                clip: true
                contentWidth: availableWidth
                thumbColor: fellowship.theme.colors.muted
                ColumnLayout {
                    width: detail.availableWidth
                    spacing: 8
                    GridLayout {
                        Layout.fillWidth: true
                        columns: detail.availableWidth >= 720 ? 2 : 1
                        Label {
                            objectName: "questline-fellowship-title"
                            text: fellowship.selected ? fellowship.selected.title : ""
                            color: fellowship.accent
                            font { pixelSize: fellowship.theme.fontSize + 4; bold: true }
                        }
                        Row {
                            spacing: 6
                            ActionButton {
                                objectName: "questline-fellowship-tasks"
                                label: qsTranslate("Spectrum", "View tasks")
                                onClicked: fellowship.campaignChosen(fellowship.selected.id, "Tasks")
                            }
                            ActionButton {
                                objectName: "questline-fellowship-scrolls"
                                label: qsTranslate("Spectrum", "View scrolls")
                                onClicked: fellowship.campaignChosen(fellowship.selected.id, "Scrolls")
                            }
                            ActionButton {
                                objectName: "questline-fellowship-invite"
                                visible: fellowship.owner && fellowship.open && !!fellowship.snapshot.widget_campaign_invite
                                main: true
                                label: qsTranslate("Spectrum", "Invite a companion")
                                onClicked: fellowship.inviteRequested(fellowship.selected.id)
                            }
                        }
                    }
                    Label {
                        text: fellowship.selected ? fellowship.selected.description || "" : ""
                        visible: !!text
                    }
                    Label {
                        objectName: "questline-fellowship-summary"
                        text: !fellowship.selected ? "" : [
                            fellowship.selected.role ? qsTranslate("Spectrum", "Your role: %1").arg(fellowship.roleName(fellowship.selected.role)) : "",
                            qsTranslate("Spectrum", "Open quests: %1").arg(fellowship.selected.open_tasks || 0),
                            qsTranslate("Spectrum", "Completed quests: %1").arg(fellowship.selected.completed_tasks || 0),
                            qsTranslate("Spectrum", "Scrolls: %1").arg(fellowship.selected.scroll_count || 0)
                        ].filter(Boolean).join(" · ")
                        color: fellowship.theme.colors.muted
                    }
                    Label { text: qsTranslate("Spectrum", "Members"); font.bold: true }
                    Label {
                        visible: memberRows.count === 0
                        text: qsTranslate("Spectrum", "No members listed yet.")
                        color: fellowship.theme.colors.muted
                    }
                    Repeater {
                        id: memberRows
                        model: fellowship.selected ? fellowship.selected.members : []
                        Rectangle {
                            id: member
                            required property var modelData
                            readonly property bool asking: !!modelData.identity && fellowship.removing === modelData.identity
                            Layout.fillWidth: true
                            implicitHeight: Math.max(46, memberRow.implicitHeight + 12)
                            radius: 10
                            color: fellowship.theme.colors.surface_alt
                            RowLayout {
                                id: memberRow
                                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 6 }
                                Label {
                                    objectName: "questline-fellowship-member"
                                    text: member.asking ? qsTranslate("Spectrum", "Remove %1? They keep a private copy of what they already have.").arg(member.modelData.name)
                                        : [member.modelData.name + (member.modelData.me ? " " + qsTranslate("Spectrum", "(you)") : ""),
                                           member.modelData.role ? fellowship.roleName(member.modelData.role) : "",
                                           member.modelData.waiting ? qsTranslate("Spectrum", "Invited, not accepted yet") : ""].filter(Boolean).join(" · ")
                                }
                                ActionButton {
                                    objectName: "questline-member-remove-" + member.modelData.identity
                                    visible: fellowship.owner && !!fellowship.snapshot.fellowship_management && !member.modelData.me && !member.modelData.waiting
                                    enabled: !fellowship.busy
                                    backgroundColor: fellowship.theme.colors.background
                                    label: member.asking ? qsTranslate("Spectrum", "Cancel") : qsTranslate("Spectrum", "Remove")
                                    onClicked: fellowship.removing = member.asking ? "" : member.modelData.identity
                                }
                                ActionButton {
                                    objectName: "questline-member-confirm-" + member.modelData.identity
                                    visible: member.asking
                                    enabled: !fellowship.busy
                                    main: true
                                    label: qsTranslate("Spectrum", "Remove companion")
                                    onClicked: fellowship.actionRequested({action:"remove_member", project_id:fellowship.selected.id, identity:member.modelData.identity})
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
