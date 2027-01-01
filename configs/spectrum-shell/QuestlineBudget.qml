import QtQuick
import QtQuick.Layouts

GridLayout {
    id: view
    required property var theme
    required property color accent
    required property string campaignId
    property var budget: ({budget_minor:0, currency_code:"USD"})
    property var categories: []
    property var currencies: []
    property real usedMinor: 0
    readonly property real plannedMinor: budget.budget_minor || 0
    property bool canGovern: false
    property bool canSwitchCurrency: false
    property bool busy: false
    property string entryType: "Expense"
    property string editingCategory: ""
    property string newCurrency: ""
    readonly property var visibleCategories: categories.filter(item => item.entry_type === entryType)
    signal actionRequested(var payload)
    columns: width >= 760 ? 2 : 1
    columnSpacing: 14
    rowSpacing: 10
    onCampaignIdChanged: reset()
    onPlannedMinorChanged: overallField.text = plain(plannedMinor)

    function reset(): void {
        editingCategory = "";
        newCurrency = "";
        categoryName.text = "";
        overallField.text = plain(plannedMinor);
    }
    function money(minor): string {
        return budget.currency_code + " " + (minor / 100).toLocaleString(Qt.locale(), "f", 2);
    }
    function amount(text): real {
        const value = text.trim() || "0";
        if (!/^\d+(\.\d{1,2})?$/.test(value)) return -1;
        const minor = Math.round(Number(value) * 100);
        return Number.isSafeInteger(minor) ? minor : -1;
    }
    function plain(minor): string { return minor ? (minor / 100).toFixed(2) : ""; }
    component Label: Text {
        textFormat: Text.PlainText
        color: view.theme.colors.foreground
        font { family: view.theme.fontFamily; pixelSize: view.theme.fontSize }
    }
    component ActionButton: ShellButton {
        property bool main: false
        fontFamily: view.theme.fontFamily
        fontSize: view.theme.fontSize
        backgroundColor: main ? view.accent : view.theme.colors.surface_alt
        foregroundColor: main ? view.theme.colors.background : view.theme.colors.foreground
    }
    component Meter: Rectangle {
        id: meter
        property real used: 0
        property real planned: 0
        implicitHeight: 6
        radius: 3
        color: view.theme.colors.surface_alt
        Rectangle {
            width: meter.planned > 0 ? meter.width * Math.min(1, meter.used / meter.planned) : 0
            height: parent.height
            radius: 3
            color: meter.used > meter.planned ? view.theme.colors.accent_alt : view.accent
        }
    }

    Rectangle {
        Layout.preferredWidth: 320
        Layout.fillWidth: view.columns === 1
        Layout.fillHeight: view.columns === 2
        implicitHeight: overall.implicitHeight + 28
        radius: 16
        color: view.theme.colors.background
        ColumnLayout {
            id: overall
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 8
            Label { text: qsTranslate("Spectrum", "Campaign budget"); font.bold: true }
            Label {
                objectName: "questline-budget-used"
                Layout.fillWidth: true
                text: view.budget.budget_minor > 0
                    ? qsTranslate("Spectrum", "%1 of %2").arg(view.money(view.usedMinor)).arg(view.money(view.budget.budget_minor))
                    : qsTranslate("Spectrum", "%1 spent, no budget set").arg(view.money(view.usedMinor))
                wrapMode: Text.Wrap
                color: view.budget.budget_minor > 0 && view.usedMinor > view.budget.budget_minor ? view.theme.colors.accent_alt : view.accent
                font { pixelSize: view.theme.fontSize + 3; bold: true }
            }
            Meter { Layout.fillWidth: true; visible: view.budget.budget_minor > 0; used: view.usedMinor; planned: view.budget.budget_minor }
            RowLayout {
                Layout.fillWidth: true
                visible: view.canGovern
                QuestlineTextField {
                    id: overallField
                    objectName: "questline-budget-amount"
                    Layout.fillWidth: true
                    theme: view.theme
                    maximumLength: 12
                    placeholderText: "0.00"
                    Component.onCompleted: text = view.plain(view.plannedMinor)
                    inputMethodHints: Qt.ImhFormattedNumbersOnly
                    onAccepted: overallSave.activate()
                }
                ActionButton {
                    id: overallSave
                    objectName: "questline-budget-save"
                    main: true
                    enabled: !view.busy && view.amount(overallField.text) >= 0 && view.amount(overallField.text) !== view.budget.budget_minor
                    label: qsTranslate("Spectrum", "Save")
                    onClicked: view.actionRequested({action:"set_budget", project_id:view.campaignId, amount_minor:view.amount(overallField.text)})
                }
            }
            RowLayout {
                Layout.fillWidth: true
                visible: view.canSwitchCurrency && view.currencies.length > 0
                Label { Layout.fillWidth: true; text: qsTranslate("Spectrum", "Currency") }
                FocusChoice {
                    objectName: "questline-currency"
                    Layout.preferredWidth: 110
                    enabled: !view.busy
                    theme: view.theme
                    model: view.currencies
                    currentIndex: view.currencies.indexOf(view.newCurrency || view.budget.currency_code)
                    onActivated: index => view.newCurrency = view.currencies[index] === view.budget.currency_code ? "" : view.currencies[index]
                }
            }
            Label {
                Layout.fillWidth: true
                visible: !!view.newCurrency
                wrapMode: Text.Wrap
                text: qsTranslate("Spectrum", "Amounts keep their numbers: 100 %1 becomes 100 %2.").arg(view.budget.currency_code).arg(view.newCurrency)
                color: view.theme.colors.muted
            }
            RowLayout {
                visible: !!view.newCurrency
                ActionButton {
                    objectName: "questline-currency-save"
                    main: true
                    enabled: !view.busy
                    label: qsTranslate("Spectrum", "Change currency")
                    onClicked: view.actionRequested({action:"set_currency", project_id:view.campaignId, currency:view.newCurrency})
                }
                ActionButton { label: qsTranslate("Spectrum", "Cancel"); onClicked: view.newCurrency = "" }
            }
        }
    }
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 16
        color: view.theme.colors.background
        ColumnLayout {
            anchors { fill: parent; margins: 14 }
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                Label { text: qsTranslate("Spectrum", "Categories"); font.bold: true }
                FocusChoice {
                    objectName: "questline-category-type"
                    readonly property var types: ["Expense", "Income", "Transfer", "Adjustment"]
                    Layout.preferredWidth: 140
                    theme: view.theme
                    model: [qsTranslate("Spectrum", "Expense"), qsTranslate("Spectrum", "Income"), qsTranslate("Spectrum", "Transfer"), qsTranslate("Spectrum", "Adjustment")]
                    currentIndex: types.indexOf(view.entryType)
                    onActivated: index => { view.entryType = types[index]; view.editingCategory = ""; }
                }
                Item { Layout.fillWidth: !view.canGovern }
                QuestlineTextField {
                    id: categoryName
                    objectName: "questline-category-name"
                    visible: view.canGovern
                    Layout.fillWidth: true
                    theme: view.theme
                    maximumLength: 40
                    placeholderText: qsTranslate("Spectrum", "New category")
                    onAccepted: categoryAdd.activate()
                }
                ActionButton {
                    id: categoryAdd
                    objectName: "questline-category-add"
                    visible: view.canGovern
                    enabled: !view.busy && categoryName.text.trim().length > 0
                    label: qsTranslate("Spectrum", "Add")
                    onClicked: view.actionRequested({action:"create_category", project_id:view.campaignId, name:categoryName.text.trim(), entry_type:view.entryType})
                }
            }
            ListView {
                objectName: "questline-category-list"
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 6
                model: view.visibleCategories
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    readonly property bool editing: view.editingCategory === modelData.id
                    readonly property bool expense: modelData.entry_type === "Expense"
                    width: ListView.view.width
                    height: 46
                    radius: 10
                    color: view.theme.colors.surface_alt
                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 6 }
                        spacing: 8
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            Label { Layout.fillWidth: true; text: row.modelData.name; elide: Text.ElideRight }
                            Meter { Layout.fillWidth: true; visible: row.modelData.budget_minor > 0; color: view.theme.colors.background; used: row.modelData.spent_minor || 0; planned: row.modelData.budget_minor || 0 }
                        }
                        Label {
                            visible: row.expense && !row.editing && (row.modelData.budget_minor > 0 || row.modelData.spent_minor > 0)
                            text: row.modelData.budget_minor > 0
                                ? qsTranslate("Spectrum", "%1 of %2").arg(view.money(row.modelData.spent_minor)).arg(view.money(row.modelData.budget_minor))
                                : view.money(row.modelData.spent_minor || 0)
                            color: row.modelData.budget_minor > 0 && row.modelData.spent_minor > row.modelData.budget_minor ? view.theme.colors.accent_alt : view.theme.colors.muted
                        }
                        QuestlineTextField {
                            id: categoryAmount
                            objectName: "questline-category-amount-" + row.modelData.id
                            visible: row.editing
                            Layout.preferredWidth: 130
                            theme: view.theme
                            maximumLength: 12
                            placeholderText: "0.00"
                            onAccepted: categorySave.activate()
                            background: Rectangle { radius: 8; color: view.theme.colors.background }
                        }
                        ActionButton {
                            id: categorySave
                            objectName: "questline-category-save-" + row.modelData.id
                            visible: row.editing
                            main: true
                            enabled: !view.busy && view.amount(categoryAmount.text) >= 0
                            label: qsTranslate("Spectrum", "Save")
                            onClicked: view.actionRequested({action:"set_budget", project_id:view.campaignId, category_id:row.modelData.id, amount_minor:view.amount(categoryAmount.text)})
                        }
                        ActionButton {
                            objectName: "questline-category-edit-" + row.modelData.id
                            visible: row.expense && view.canGovern
                            backgroundColor: view.theme.colors.background
                            label: row.editing ? qsTranslate("Spectrum", "Cancel") : qsTranslate("Spectrum", "Set budget")
                            onClicked: {
                                categoryAmount.text = view.plain(row.modelData.budget_minor);
                                view.editingCategory = row.editing ? "" : row.modelData.id;
                                if (view.editingCategory) categoryAmount.forceActiveFocus();
                            }
                        }
                    }
                }
            }
        }
    }
}
