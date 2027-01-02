import QtQuick
import QtQuick.Layouts

// Orden, costo y comentarios de la tarea elegida.
Item {
    id: plan
    required property var theme
    required property color accent
    // "order", "cost" o "comments"
    required property string section
    property var task: null
    property var openTasks: []
    property var blockers: []
    property var cost: null
    property string currency: "USD"
    property var comments: []
    property var members: []
    property bool hasSteps: false
    property bool canEdit: false
    property bool canBill: false
    property bool busy: false
    property string editingId: ""
    readonly property string taskId: task ? task.id : ""
    readonly property var others: openTasks.filter(item => item.id !== taskId)
    readonly property var candidates: others.filter(item => !blockers.some(blocker => blocker.id === item.id))
    readonly property var statuses: ["NotBillable", "Unbilled", "Invoiced", "Paid"]
    readonly property bool editable: canEdit && !!task && !task.completed
    property string paymentStatus: "NotBillable"
    signal actionRequested(var payload)
    onTaskIdChanged: reset()
    onCostChanged: loadCost()
    Component.onCompleted: reset()

    function reset(): void {
        editingId = "";
        commentComposer.text = "";
        loadCost();
    }
    function loadCost(): void {
        estimatedCell.text = plain(cost ? cost.estimated_minor : null);
        actualCell.text = plain(cost ? cost.actual_minor : null);
        billableCell.text = plain(cost ? cost.billable_minor : null);
        paymentStatus = cost ? cost.payment_status : "NotBillable";
    }
    function plain(minor): string { return minor === null || minor === undefined ? "" : (minor / 100).toFixed(2); }
    function minor(text): var {
        const value = text.trim();
        if (!value) return null;
        const amount = /^\d+(\.\d{1,2})?$/.test(value) ? Math.round(Number(value) * 100) : -1;
        return Number.isSafeInteger(amount) ? amount : -1;
    }
    function saveCost(): void {
        const payload = {action:"set_task_cost", id:taskId, estimated_minor:minor(estimatedCell.text), actual_minor:minor(actualCell.text)};
        if (canBill) { payload.billable_minor = minor(billableCell.text); payload.payment_status = paymentStatus; }
        actionRequested(payload);
    }
    function statusName(status): string {
        return ({NotBillable:qsTranslate("Spectrum", "Not billed"), Unbilled:qsTranslate("Spectrum", "To bill"),
            Invoiced:qsTranslate("Spectrum", "Invoiced"), Paid:qsTranslate("Spectrum", "Paid")})[status] || status;
    }
    component Label: Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: plan.theme.colors.foreground
        font { family: plan.theme.fontFamily; pixelSize: plan.theme.fontSize }
    }
    component ActionButton: ShellButton {
        property bool main: false
        enabled: !plan.busy
        fontFamily: plan.theme.fontFamily
        fontSize: plan.theme.fontSize
        backgroundColor: main ? plan.accent : plan.theme.colors.surface_alt
        foregroundColor: main ? plan.theme.colors.background : plan.theme.colors.foreground
    }
    component Money: ColumnLayout {
        property string heading: ""
        property string name: ""
        property alias text: moneyField.text
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        spacing: 4
        Label { text: parent.heading; color: plan.theme.colors.muted }
        QuestlineTextField {
            id: moneyField
            objectName: parent.name
            Layout.fillWidth: true
            theme: plan.theme
            enabled: plan.editable
            placeholderText: "0.00"
            inputMethodHints: Qt.ImhFormattedNumbersOnly
        }
    }
    component Row: Rectangle {
        default property alias content: rowHolder.data
        Layout.fillWidth: true
        implicitHeight: rowHolder.implicitHeight + 14
        radius: 8
        color: plan.theme.colors.surface_alt
        RowLayout { id: rowHolder; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 8 } spacing: 8 }
    }

    Flickable {
        anchors.fill: parent
        visible: plan.section === "order"
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentHeight: orderContent.implicitHeight
        ColumnLayout {
            id: orderContent
            width: parent.width
            spacing: 6
            Label { text: plan.blockers.length ? qsTranslate("Spectrum", "Finish first:") : qsTranslate("Spectrum", "Nothing has to be finished before this task."); color: plan.theme.colors.muted }
            Repeater {
                model: plan.blockers
                Row {
                    id: blocker
                    required property var modelData
                    Label { text: (blocker.modelData.completed ? "✓ " : "") + blocker.modelData.title; font.strikeout: blocker.modelData.completed }
                    ActionButton {
                        objectName: "questline-blocker-remove-" + blocker.modelData.id
                        backgroundColor: plan.theme.colors.background
                        visible: plan.editable
                        label: qsTranslate("Spectrum", "Remove")
                        onClicked: plan.actionRequested({action:"set_blocker", id:plan.taskId, blocker_id:blocker.modelData.id, blocked:false})
                    }
                }
            }
            GridLayout {
                Layout.fillWidth: true
                visible: plan.editable && plan.others.length > 0
                columns: width >= 480 ? 2 : 1
                FocusChoice {
                    objectName: "questline-blocker-add"
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    enabled: !plan.busy && plan.candidates.length > 0
                    theme: plan.theme
                    model: plan.candidates.map(item => item.title)
                    displayText: qsTranslate("Spectrum", "Wait for another task…")
                    onActivated: index => plan.actionRequested({action:"set_blocker", id:plan.taskId, blocker_id:plan.candidates[index].id, blocked:true})
                }
                FocusChoice {
                    objectName: "questline-become-step"
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    visible: !plan.hasSteps && plan.blockers.length === 0
                    enabled: !plan.busy
                    theme: plan.theme
                    model: plan.others.map(item => item.title)
                    displayText: qsTranslate("Spectrum", "Turn into a step of…")
                    onActivated: index => plan.actionRequested({action:"move_task", id:plan.taskId, parent_id:plan.others[index].id})
                }
            }
        }
    }
    Flickable {
        anchors.fill: parent
        visible: plan.section === "cost"
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentHeight: costContent.implicitHeight
        ColumnLayout {
            id: costContent
            width: parent.width
            spacing: 8
            GridLayout {
                Layout.fillWidth: true
                columns: width >= 600 ? 4 : 2
                columnSpacing: 8
                rowSpacing: 8
                Money { id: estimatedCell; name: "questline-cost-estimated"; heading: qsTranslate("Spectrum", "Estimated") + " " + plan.currency }
                Money { id: actualCell; name: "questline-cost-actual"; heading: qsTranslate("Spectrum", "Real cost") + " " + plan.currency }
                Money { id: billableCell; visible: plan.canBill; name: "questline-cost-billable"; heading: qsTranslate("Spectrum", "Charge for it") + " " + plan.currency }
                ColumnLayout {
                    visible: plan.canBill
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: 4
                    Label { text: qsTranslate("Spectrum", "Payment"); color: plan.theme.colors.muted }
                    FocusChoice {
                        objectName: "questline-cost-status"
                        enabled: plan.editable
                        Layout.fillWidth: true
                        theme: plan.theme
                        model: plan.statuses.map(plan.statusName)
                        currentIndex: Math.max(0, plan.statuses.indexOf(plan.paymentStatus))
                        onActivated: index => plan.paymentStatus = plan.statuses[index]
                    }
                }
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                visible: plan.editable
                ActionButton {
                    objectName: "questline-cost-save"
                    main: true
                    enabled: !plan.busy && [estimatedCell, actualCell, billableCell].every(field => plan.minor(field.text) !== -1)
                    label: qsTranslate("Spectrum", "Save cost")
                    onClicked: plan.saveCost()
                }
                ActionButton {
                    objectName: "questline-cost-record"
                    visible: !!plan.cost && !plan.cost.recorded && (plan.cost.actual_minor || plan.cost.estimated_minor || 0) > 0
                    label: qsTranslate("Spectrum", "Add expense to Treasury")
                    onClicked: plan.actionRequested({action:"record_task_cost", id:plan.taskId})
                }
                Label { width: implicitWidth; visible: !!plan.cost && plan.cost.recorded; text: qsTranslate("Spectrum", "Already in the Treasury"); color: plan.theme.colors.muted }
            }
        }
    }
    ColumnLayout {
        anchors.fill: parent
        visible: plan.section === "comments"
        spacing: 6
        Label { visible: plan.comments.length === 0; text: qsTranslate("Spectrum", "No comments yet."); color: plan.theme.colors.muted }
        ListView {
            objectName: "questline-comments"
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            boundsBehavior: Flickable.StopAtBounds
            model: plan.comments
            onCountChanged: Qt.callLater(positionViewAtEnd)
            delegate: Rectangle {
                id: comment
                required property var modelData
                width: ListView.view.width
                implicitHeight: commentRow.implicitHeight + 14
                radius: 8
                color: plan.theme.colors.surface_alt
                RowLayout {
                    id: commentRow
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 8 }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Label { text: comment.modelData.author + "  ·  " + comment.modelData.day + " " + comment.modelData.time + (comment.modelData.edited ? "  ·  " + qsTranslate("Spectrum", "edited") : ""); color: plan.accent }
                        Label { text: comment.modelData.text }
                    }
                    ActionButton {
                        objectName: "questline-comment-edit-" + comment.modelData.id
                        backgroundColor: plan.theme.colors.background
                        visible: comment.modelData.mine && plan.canEdit
                        label: qsTranslate("Spectrum", "Edit")
                        onClicked: { plan.editingId = comment.modelData.id; commentComposer.text = comment.modelData.text; }
                    }
                    ActionButton {
                        objectName: "questline-comment-delete-" + comment.modelData.id
                        backgroundColor: plan.theme.colors.background
                        visible: comment.modelData.mine && plan.canEdit
                        label: qsTranslate("Spectrum", "Delete")
                        onClicked: plan.actionRequested({action:"delete_comment", id:plan.taskId, comment_id:comment.modelData.id})
                    }
                }
            }
        }
        QuestlineComposer {
            id: commentComposer
            name: "questline-comment"
            visible: plan.canEdit
            Layout.fillWidth: true
            theme: plan.theme
            accent: plan.accent
            members: plan.members
            busy: plan.busy
            placeholder: qsTranslate("Spectrum", "Comment — use @ to mention someone")
            actionLabel: plan.editingId ? qsTranslate("Spectrum", "Save") : qsTranslate("Spectrum", "Send")
            onSubmitted: text => plan.actionRequested(plan.editingId ? {action:"edit_comment", id:plan.taskId, comment_id:plan.editingId, content:text}
                : {action:"add_comment", id:plan.taskId, content:text})
        }
    }
}
