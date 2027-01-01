import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

ColumnLayout {
    id: manager
    required property var theme
    property var archived: []
    property bool busy: false
    property string mode: ""
    property string campaignId: ""
    property bool shared: false
    property bool canClose: true
    property string confirming: ""
    signal actionRequested(var payload)
    spacing: 12
    visible: mode !== ""

    function openForm(campaign): void {
        campaignId = campaign ? campaign.id : "";
        nameField.text = campaign ? campaign.name : "";
        descriptionField.text = campaign ? campaign.description || "" : "";
        shared = !!campaign && !!campaign.is_shared;
        canClose = !shared || campaign.role === "Owner";
        confirming = "";
        mode = "form";
        Qt.callLater(() => nameField.forceActiveFocus());
    }
    function openArchive(): void { confirming = ""; mode = "archive"; }
    function close(): void { mode = ""; confirming = ""; }
    function save(): void {
        if (!saveButton.enabled) return;
        const payload = {action:campaignId ? "update_campaign" : "create_campaign", name:nameField.text.trim(), description:descriptionField.text};
        if (campaignId) payload.project_id = campaignId;
        actionRequested(payload);
    }
    function contents(campaign): string {
        return qsTranslate("Spectrum", "%1 tasks · %2 scrolls").arg(campaign.task_count).arg(campaign.scroll_count);
    }
    component ActionButton: ShellButton {
        property bool main: false
        fontFamily: manager.theme.fontFamily
        fontSize: manager.theme.fontSize
        backgroundColor: main ? manager.theme.colors.accent : manager.theme.colors.surface_alt
        foregroundColor: main ? manager.theme.colors.background : manager.theme.colors.foreground
        enabled: !manager.busy
    }
    component Heading: Text {
        color: manager.theme.colors.foreground
        font { family: manager.theme.fontFamily; pixelSize: manager.theme.fontSize + 4; bold: true }
    }

    ColumnLayout {
        visible: manager.mode === "form"
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 12
        Heading { text: manager.campaignId ? qsTranslate("Spectrum", "Edit campaign") : qsTranslate("Spectrum", "New campaign") }
        QuestlineTextField {
            id: nameField
            objectName: "questline-campaign-name"
            Layout.fillWidth: true
            theme: manager.theme
            maximumLength: 80
            placeholderText: qsTranslate("Spectrum", "Campaign name")
            onAccepted: manager.save()
        }
        Controls.ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            background: Rectangle { radius: 8; color: manager.theme.colors.background }
            Controls.TextArea {
                id: descriptionField
                objectName: "questline-campaign-description"
                padding: 12
                wrapMode: TextEdit.Wrap
                textFormat: TextEdit.PlainText
                placeholderText: qsTranslate("Spectrum", "Description (optional)")
                color: manager.theme.colors.foreground
                placeholderTextColor: manager.theme.colors.muted
                selectionColor: manager.theme.colors.accent
                selectedTextColor: manager.theme.colors.background
                font { family: manager.theme.fontFamily; pixelSize: manager.theme.fontSize }
                background: null
                KeyNavigation.priority: KeyNavigation.BeforeItem
                KeyNavigation.tab: saveButton
            }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: manager.confirming === ""
            ActionButton {
                id: saveButton
                objectName: "questline-campaign-save"
                main: true
                label: manager.campaignId ? qsTranslate("Spectrum", "Save") : qsTranslate("Spectrum", "Create campaign")
                enabled: !manager.busy && nameField.text.trim().length > 0 && descriptionField.length <= 4000
                onClicked: manager.save()
            }
            ActionButton { label: qsTranslate("Spectrum", "Cancel"); onClicked: manager.close() }
            Item { Layout.fillWidth: true }
            ActionButton {
                objectName: "questline-campaign-complete"
                visible: !!manager.campaignId && manager.canClose
                label: qsTranslate("Spectrum", "Complete campaign")
                onClicked: manager.confirming = "complete_campaign"
            }
            ActionButton {
                objectName: "questline-campaign-archive"
                visible: !!manager.campaignId && manager.canClose
                label: qsTranslate("Spectrum", "Archive campaign")
                onClicked: manager.confirming = "archive_campaign"
            }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: manager.confirming !== ""
            Text {
                Layout.fillWidth: true
                text: manager.shared ? (manager.confirming === "complete_campaign"
                        ? qsTranslate("Spectrum", "Complete this campaign for everyone? You earn 200 XP and it moves to Archived.")
                        : qsTranslate("Spectrum", "Archive this campaign for everyone? You can restore it later."))
                    : manager.confirming === "complete_campaign"
                    ? qsTranslate("Spectrum", "Complete this campaign? You earn 200 XP and it moves to Archived.")
                    : qsTranslate("Spectrum", "Archive this campaign? You can restore it later.")
                wrapMode: Text.Wrap
                color: manager.theme.colors.foreground
                font { family: manager.theme.fontFamily; pixelSize: manager.theme.fontSize }
            }
            ActionButton { label: qsTranslate("Spectrum", "Cancel"); onClicked: manager.confirming = "" }
            ActionButton {
                objectName: "questline-campaign-confirm"
                main: true
                label: manager.confirming === "complete_campaign" ? qsTranslate("Spectrum", "Complete campaign") : qsTranslate("Spectrum", "Archive campaign")
                onClicked: manager.actionRequested({action:manager.confirming, project_id:manager.campaignId})
            }
        }
    }

    ColumnLayout {
        visible: manager.mode === "archive"
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            Heading { Layout.fillWidth: true; text: qsTranslate("Spectrum", "Archived campaigns") }
            ActionButton { label: qsTranslate("Spectrum", "Back"); onClicked: manager.close() }
        }
        ListView {
            id: archiveList
            objectName: "questline-archived-campaigns"
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 7
            model: manager.archived
            Controls.ScrollBar.vertical: ThinScrollBar { thumbColor: manager.theme.colors.muted }
            delegate: Rectangle {
                id: archivedRow
                required property var modelData
                readonly property bool asking: manager.confirming === modelData.id
                width: ListView.view.width
                height: archivedContent.implicitHeight + 20
                radius: 10
                color: manager.theme.colors.surface_alt
                RowLayout {
                    id: archivedContent
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            Layout.fillWidth: true
                            text: archivedRow.modelData.name
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: manager.theme.colors.foreground
                            font { family: manager.theme.fontFamily; pixelSize: manager.theme.fontSize + 2; bold: true }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: archivedRow.asking
                                ? qsTranslate("Spectrum", "Delete this campaign and everything in it (%1)? It is also deleted on your other PCs.").arg(manager.contents(archivedRow.modelData))
                                : (archivedRow.modelData.completed ? qsTranslate("Spectrum", "Completed") + " · " : "") + (archivedRow.modelData.is_shared ? qsTranslate("Spectrum", "Shared") + " · " : "") + manager.contents(archivedRow.modelData)
                            wrapMode: Text.Wrap
                            color: archivedRow.asking ? manager.theme.colors.foreground : manager.theme.colors.muted
                            font { family: manager.theme.fontFamily; pixelSize: manager.theme.fontSize }
                        }
                    }
                    ActionButton {
                        backgroundColor: manager.theme.colors.background
                        objectName: "questline-archived-restore-" + archivedRow.modelData.id
                        visible: !archivedRow.asking
                        label: qsTranslate("Spectrum", "Restore")
                        onClicked: manager.actionRequested({action:"restore_campaign", project_id:archivedRow.modelData.id})
                    }
                    ActionButton {
                        backgroundColor: manager.theme.colors.background
                        objectName: "questline-archived-delete-" + archivedRow.modelData.id
                        visible: !archivedRow.modelData.is_shared
                        label: archivedRow.asking ? qsTranslate("Spectrum", "Cancel") : qsTranslate("Spectrum", "Delete")
                        onClicked: manager.confirming = archivedRow.asking ? "" : archivedRow.modelData.id
                    }
                    ActionButton {
                        objectName: "questline-archived-confirm-" + archivedRow.modelData.id
                        visible: archivedRow.asking
                        main: true
                        label: qsTranslate("Spectrum", "Delete permanently")
                        onClicked: manager.actionRequested({action:"delete_campaign", project_id:archivedRow.modelData.id})
                    }
                }
            }
        }
    }
}
