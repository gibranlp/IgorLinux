import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: editor
    required property var theme
    property var account: null
    property string campaignId: ""
    property bool expanded: false
    property bool busy: false
    property bool confirming: false
    property var viewport: null
    property string name: ""
    property string kind: "Spending"
    property string status: "Available"
    property string period: "Annual"
    property string rate: "0.00"
    readonly property string key: account ? account.id : "new"
    readonly property color fieldColor: account ? theme.colors.background : theme.colors.surface_alt
    readonly property bool savings: kind === "Savings"
    readonly property bool valid: name.trim().length > 0 && (!savings || (/^\d+(\.\d{1,2})?$/.test(rate) && Number(rate) <= 10000))
    signal actionRequested(var payload)
    spacing: 6

    function load(): void {
        const source = account || ({});
        name = source.name || "";
        kind = source.kind || "Spending";
        status = source.savings_status || "Available";
        period = source.interest_period || "Annual";
        rate = ((source.interest_rate_bps || 0) / 100).toFixed(2);
        confirming = false;
    }
    function toggle(): void {
        if (!expanded) load();
        expanded = !expanded;
    }
    function reveal(item): void {
        if (!viewport) return;
        const position = item.mapToItem(viewport.contentItem,0,0);
        if (position.y < viewport.contentY) viewport.contentY = position.y;
        else if (position.y + item.height > viewport.contentY + viewport.height)
            viewport.contentY = position.y + item.height - viewport.height;
    }
    function save(): void {
        if (!saveButton.enabled) return;
        const payload = {action:account ? "update_account" : "create_account", name:name.trim(), kind:kind};
        if (account) { payload.id = account.id; payload.version = account.version; }
        else payload.project_id = campaignId;
        if (savings) { payload.savings_status = status; payload.interest_rate = rate; payload.interest_period = period; }
        actionRequested(payload);
    }
    component EditorButton: ShellButton {
        Layout.fillWidth: true
        fontFamily: editor.theme.fontFamily
        fontSize: editor.theme.fontSize - 1
        backgroundColor: editor.fieldColor
        foregroundColor: editor.theme.colors.foreground
        onActiveFocusChanged: if (activeFocus) editor.reveal(this)
    }
    component Caption: Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: editor.theme.colors.foreground
        font { family: editor.theme.fontFamily; pixelSize: editor.theme.fontSize - 1 }
    }

    EditorButton {
        objectName: "questline-account-edit-" + editor.key
        label: editor.expanded ? qsTranslate("Spectrum", "Cancel") : editor.account ? qsTranslate("Spectrum", "Edit") : qsTranslate("Spectrum", "+ New account")
        onClicked: editor.toggle()
    }
    ColumnLayout {
        visible: editor.expanded
        Layout.fillWidth: true
        spacing: 6
        QuestlineTextField {
            id: nameField
            objectName: "questline-account-name-" + editor.key
            Layout.fillWidth: true
            theme: editor.theme
            maximumLength: 40
            placeholderText: qsTranslate("Spectrum", "Account name")
            background: Rectangle { radius: 8; color: editor.fieldColor; border.width: nameField.activeFocus ? 1 : 0; border.color: editor.theme.colors.accent }
            text: editor.name
            onTextEdited: editor.name = text
            onActiveFocusChanged: if (activeFocus) editor.reveal(nameField)
            onAccepted: editor.save()
        }
        FocusChoice {
            id: kindChoice
            objectName: "questline-account-kind-" + editor.key
            Layout.fillWidth: true
            theme: editor.theme
            translateModel: true
            model: ["Spending", "Savings", "Cash", "Other"]
            currentIndex: Math.max(0, model.indexOf(editor.kind))
            onActivated: editor.kind = model[currentIndex]
            onActiveFocusChanged: if (activeFocus) editor.reveal(kindChoice)
        }
        Caption { visible: editor.savings; text: qsTranslate("Spectrum", "Savings availability") }
        FocusChoice {
            id: statusChoice
            visible: editor.savings
            objectName: "questline-savings-status-" + editor.key
            Layout.fillWidth: true
            theme: editor.theme
            translateModel: true
            model: ["Available", "Invested"]
            currentIndex: editor.status === "Invested" ? 1 : 0
            onActivated: editor.status = model[currentIndex]
            onActiveFocusChanged: if (activeFocus) editor.reveal(statusChoice)
        }
        Caption { visible: editor.savings; text: qsTranslate("Spectrum", "Interest rate (%)") }
        QuestlineTextField {
            id: rateField
            visible: editor.savings
            objectName: "questline-savings-rate-" + editor.key
            Layout.fillWidth: true
            theme: editor.theme
            background: Rectangle { radius: 8; color: editor.fieldColor; border.width: rateField.activeFocus ? 1 : 0; border.color: editor.theme.colors.accent }
            text: editor.rate
            onTextEdited: editor.rate = text
            onActiveFocusChanged: if (activeFocus) editor.reveal(rateField)
        }
        FocusChoice {
            id: periodChoice
            visible: editor.savings
            objectName: "questline-savings-period-" + editor.key
            Layout.fillWidth: true
            theme: editor.theme
            translateModel: true
            model: ["Monthly", "Annual"]
            currentIndex: editor.period === "Monthly" ? 0 : 1
            onActivated: editor.period = model[currentIndex]
            onActiveFocusChanged: if (activeFocus) editor.reveal(periodChoice)
        }
        Caption {
            visible: editor.savings
            text: qsTranslate("Spectrum", "Estimates only. No automatic interest entries.")
            color: editor.theme.colors.muted
        }
        EditorButton {
            id: saveButton
            objectName: "questline-account-save-" + editor.key
            label: editor.account ? qsTranslate("Spectrum", "Save") : qsTranslate("Spectrum", "Create account")
            enabled: editor.valid && !editor.busy
            backgroundColor: editor.theme.colors.accent
            foregroundColor: editor.theme.colors.background
            onClicked: editor.save()
        }
        EditorButton {
            objectName: "questline-account-delete-" + editor.key
            visible: !!editor.account
            enabled: !editor.busy
            label: editor.confirming ? qsTranslate("Spectrum", "Delete permanently") : qsTranslate("Spectrum", "Delete")
            onClicked: {
                if (editor.confirming) editor.actionRequested({action:"delete_account", id:editor.account.id});
                else editor.confirming = true;
            }
        }
    }
}
